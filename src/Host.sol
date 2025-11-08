// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {ERC721Holder} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Holder.sol";
import {BlindAuction} from "./Auction.sol";
import {DomainStorage} from "./Storage.sol";
import {AuctionSummary, SummaryFormulator} from "./utils/Summary.sol";
import {AuctionHistory} from "./History.sol";
import {Phase} from "./utils/Structures.sol";

contract AuctionHost is ERC721Holder {
    /* ========== STATE VARIABLES ========== */

    DomainStorage public immutable domainStorage; // the main storage
    address public immutable admin;
    AuctionHistory auctionHistory;

    receive() external payable {
        // Accept proceeds from finalized auctions.
    }

    /* ========== EVENTS ========== */

    event AuctionCreated(
        uint256 indexed tokenID,
        string indexed domain,
        address auction,
        address beneficiary,
        uint256 commitDuration,
        uint256 revealDuration
    );

    event AuctionFinalized(uint256 indexed tokenID, string indexed domain, address winner, uint256 winningBid);

    /* ========== MODIFIERS ========== */

    /// @notice Modifier to restrict access to admin only.
    modifier onlyAdmin() {
        require(msg.sender == admin, "Not authorized");
        _;
    }

    /// @notice Modifier to ensure a valid address.
    modifier validAddress(address payable beneficiary) {
        require(beneficiary != address(0), "Invalid beneficiary address");
        _;
    }

    /// @notice Modifier to ensure a domain is not already being auctioned.
    modifier notBeingAuctioned(string memory domain) {
        uint256 tokenID = domainStorage.queryIDByName(domain);
        if (tokenID != 0) {
            AuctionSummary memory summary = auctionHistory.computeSummary(tokenID);
            if (summary.auction != address(0)) {
                require(summary.finalized, "Domain is already being auctioned");
            }
        }
        _;
    }

    /// @notice Modifier to ensure an auction can be finalized.
    modifier auctionFinalizable(uint256 tokenID) {
        AuctionSummary memory summary = auctionHistory.computeSummary(tokenID);
        require(summary.auction != address(0), "No auction found for this tokenID");
        require(summary.phase == Phase.Ended, "Auction is not yet ended");
        require(!summary.finalized, "Auction already been finalized");
        _;
    }

    /* ========== CONSTRUCTOR ========== */

    constructor(DomainStorage domainStorage_, AuctionHistory auctionHistory_) {
        domainStorage = domainStorage_;
        auctionHistory = auctionHistory_;
        admin = msg.sender;
    }

    /* ========== FUNCTIONALITY METHODS ========== */

    /// @notice Declare a new domain owned by the Host contract.
    /// @param domain The domain name to declare.
    /// @return tokenID The token ID of the newly declared domain.
    function declareDomain(string calldata domain) external onlyAdmin returns (uint256) {
        uint256 tokenID = domainStorage.registerOrRetrieveDomain(address(this), domain);
        return tokenID;
    }

    /// @notice Declare a new domain owned by a specified owner.
    /// @param owner The address of the domain owner.
    /// @param domain The domain name to declare.
    /// @return tokenID The token ID of the newly declared domain.
    function declareDomainFor(address owner, string calldata domain) external onlyAdmin returns (uint256) {
        uint256 tokenID = domainStorage.registerOrRetrieveDomain(owner, domain);
        return tokenID;
    }

    /// @notice Create a new blind auction for a specified domain.
    /// @param beneficiary The address to receive the auction proceeds.
    /// @param domain The domain name to be auctioned.
    /// @param commitDuration The duration of the commit phase in seconds.
    /// @param revealDuration The duration of the reveal phase in seconds.
    /// @return tokenID The token ID of the domain being auctioned.
    /// @return auctionAddress The address of the newly created auction contract.
    function createAuctionFor(
        address payable beneficiary,
        string memory domain,
        uint256 commitDuration,
        uint256 revealDuration
    ) public validAddress(beneficiary) notBeingAuctioned(domain) returns (uint256 tokenID, address auctionAddress) {
        require(commitDuration > 0, "Duration must be greater than zero");
        require(revealDuration > 0, "Duration must be greater than zero");

        uint256 existingTokenID = domainStorage.queryIDByName(domain);
        require(existingTokenID != 0, "Domain not registered");
        require(domainStorage.ownerOf(existingTokenID) == beneficiary, "Address is not the owner of the domain");

        BlindAuction auction = new BlindAuction(commitDuration, revealDuration, beneficiary);
        AuctionSummary memory summary =
            SummaryFormulator.buildSummary(existingTokenID, domainStorage, auction, beneficiary, address(this));

        auctionHistory.upsertAuction(existingTokenID, summary);

        domainStorage.transferDomain(beneficiary, address(this), existingTokenID);
        tokenID = existingTokenID;
        auctionAddress = address(auction);
    }

    /// @notice Finalize an ended auction for a specified domain.
    ///     Handles problems like no valid bids/no winner.
    /// @param tokenID The token ID of the domain whose auction is to be finalized.
    function finalizeAuction(uint256 tokenID)
        public
        auctionFinalizable(tokenID)
        returns (AuctionSummary memory updated)
    {
        AuctionSummary memory current = auctionHistory.computeSummary(tokenID);
        BlindAuction auction = BlindAuction(current.auction);

        bool success = auction.finishAuction();

        updated = auctionHistory.computeSummary(tokenID);
        updated.finalized = true;

        if (success) {
            domainStorage.transferDomain(address(this), updated.winner, tokenID);
            updated.owner = updated.winner;
            emit AuctionFinalized(tokenID, updated.domain, updated.winner, updated.winningBid);
        } else {
            domainStorage.transferDomain(address(this), updated.beneficiary, tokenID);
            updated.owner = updated.beneficiary;
            updated.winner = updated.beneficiary;
            updated.winningBid = 0;
            emit AuctionFinalized(tokenID, updated.domain, updated.beneficiary, 0);
        }

        auctionHistory.removeAuction(tokenID);
        auctionHistory.recordAuction(updated);
    }

    /// @notice Finalize an ended auction for a specified domain by its name.
    /// @param domain The domain name whose auction is to be finalized.
    function finalizeAuction(string memory domain) public {
        uint256 tokenID = domainStorage.queryIDByName(domain);
        finalizeAuction(tokenID);
    }

    /* ========== VIEW METHODS ========== */

    /// @notice Reverse resolve an address to its associated domain names.
    /// @param addr The address to reverse resolve.
    /// @return domainNames An array of domain names associated with the address.
    function reverseResolve(address addr) external view returns (string[] memory) {
        return domainStorage.reverseResolve(addr);
    }

    /// @notice Resolve a domain name to its owner's address.
    /// @param domain The domain name to resolve.
    /// @return owner The address of the domain owner.
    function resolve(string calldata domain) external view returns (address) {
        return domainStorage.resolve(domain);
    }

    /// @notice List all auctions ever created. ongoing + finalized
    /// @return summaries An array of AuctionSummary structs for all auctions.
    function listAllAuctions() external view returns (AuctionSummary[] memory) {
        return auctionHistory.listAllAuctions();
    }

    /// @notice List all ongoing auctions.
    /// @return summaries An array of AuctionSummary structs for ongoing auctions.
    function listOngoingAuctions() external view returns (AuctionSummary[] memory) {
        return auctionHistory.listOngoingAuctions();
    }

    /// @notice List all registered domains along with their current owners.
    /// @return domains An array of domain names.
    /// @return owners An array of addresses corresponding to the owners of the domains.
    function listRegisteredDomains() external view returns (string[] memory, address[] memory) {
        return auctionHistory.listRegisteredDomains();
    }

    /// @notice Get the auction summary for a specific token ID.
    /// @param tokenID The token ID of the domain.
    /// @return AuctionSummary The AuctionSummary struct for the specified token ID.
    function getAuctionSummary(uint256 tokenID) external view returns (AuctionSummary memory) {
        return auctionHistory.computeSummary(tokenID);
    }
}
