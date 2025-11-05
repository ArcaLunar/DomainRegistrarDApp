// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {ERC721Holder} from "@openzeppelin/contracts/token/ERC721/utils/ERC721Holder.sol";
import {BlindAuction} from "./Auction.sol";
import {DomainStorage} from "./Storage.sol";
import {AuctionSummary} from "./utils/Summary.sol";
import {Phase} from "./utils/Structures.sol";

contract AuctionHost is ERC721Holder {
    /* ========== STATE VARIABLES ========== */

    DomainStorage public immutable domainStorage; // the main storage
    mapping(uint256 => AuctionSummary) private auctionsByID; // tokenID => summary of ongoing auction
    uint256[] private auctionTokenIDs; // list of tokenIDs with ongoing auctions
    address public immutable admin;
    AuctionSummary[] public allAuctions;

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
            AuctionSummary memory summary = auctionsByID[tokenID];
            if (summary.auction != address(0)) {
                require(summary.finalized, "Domain is already being auctioned");
            }
        }
        _;
    }

    /// @notice Modifier to ensure an auction can be finalized.
    modifier auctionFinalizable(uint256 tokenID) {
        AuctionSummary memory summary = _computeSummary(tokenID);
        require(summary.auction != address(0), "No auction found for this tokenID");
        require(summary.phase == Phase.Ended, "Auction is not yet ended");
        require(!summary.finalized, "Auction already been finalized");
        _;
    }

    /* ========== CONSTRUCTOR ========== */

    constructor() {
        domainStorage = new DomainStorage();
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
        auctionAddress = _recordAuction(existingTokenID, auction, beneficiary, commitDuration, revealDuration);
        domainStorage.transferDomain(beneficiary, address(this), existingTokenID);
        tokenID = existingTokenID;
    }

    /// @notice Finalize an ended auction for a specified domain.
    ///     Handles problems like no valid bids/no winner.
    /// @param tokenID The token ID of the domain whose auction is to be finalized.
    function finalizeAuction(uint256 tokenID) public auctionFinalizable(tokenID) returns (AuctionSummary memory updated) {
        AuctionSummary memory current = _computeSummary(tokenID);
        BlindAuction auction = BlindAuction(current.auction);

        bool success = auction.finishAuction();

        updated = _computeSummary(tokenID);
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
        
        delete(auctionsByID[tokenID]);
        _removeTokenID(tokenID);

        allAuctions.push(updated);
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
        uint256 totalDomains = auctionTokenIDs.length + allAuctions.length;
        AuctionSummary[] memory summaries = new AuctionSummary[](totalDomains);
        for (uint256 i = 0; i < auctionTokenIDs.length; i++) {
            summaries[i] = _computeSummary(auctionTokenIDs[i]);
        }
        for (uint256 j = 0; j < allAuctions.length; j++) {
            summaries[auctionTokenIDs.length + j] = allAuctions[j];
        }
        return summaries;
    }

    /// @notice List all ongoing auctions.
    /// @return summaries An array of AuctionSummary structs for ongoing auctions.
    function listOngoingAuctions() external view returns (AuctionSummary[] memory) {
        uint256 totalDomains = auctionTokenIDs.length;
        AuctionSummary[] memory summaries = new AuctionSummary[](totalDomains);
        for (uint256 i = 0; i < totalDomains; i++) {
            summaries[i] = _computeSummary(auctionTokenIDs[i]);
        }
        return summaries;
    }

    /// @notice List all registered domains along with their current owners.
    /// @return domains An array of domain names.
    /// @return owners An array of addresses corresponding to the owners of the domains.
    function listRegisteredDomains() external view returns (string[] memory, address[] memory) {
        uint256 totalDomains = domainStorage.totalDomains();
        string[] memory domains = new string[](totalDomains);
        address[] memory owners = new address[](totalDomains);

        for (uint256 i = 1; i <= totalDomains; i++) {
            domains[i - 1] = domainStorage.tokenURI(i);
            owners[i - 1] = domainStorage.ownerOf(i);
        }

        // update for those ongoing auctions, their ownership is indeed the beneficiary, not the host
        for (uint256 i = 0; i < auctionTokenIDs.length; i++) {
            uint256 tokenID = auctionTokenIDs[i];
            AuctionSummary memory summary = _computeSummary(tokenID);
            if (summary.phase == Phase.Commit || summary.phase == Phase.Reveal) {
                owners[tokenID - 1] = summary.beneficiary;
            }
        }

        return (domains, owners);
    }

    /// @notice Get the auction summary for a specific token ID.
    /// @param tokenID The token ID of the domain.
    /// @return AuctionSummary The AuctionSummary struct for the specified token ID.
    function getAuctionSummary(uint256 tokenID) external view returns (AuctionSummary memory) {
        return auctionsByID[tokenID];
    }

    /* ========== HELPER FUNCTIONS ========== */

    /// @notice Update the auction summary for a given token ID.
    /// @param tokenID The token ID of the domain.
    function _computeSummary(uint256 tokenID) internal view returns (AuctionSummary memory) {
        AuctionSummary memory summary = auctionsByID[tokenID];
        if (summary.auction == address(0)) return summary;

        BlindAuction auction = BlindAuction(summary.auction);
        summary.phase = auction.getPhase();
        summary.finalized = auction.ended();
        summary.commitEnd = auction.commitEnd();
        summary.revealEnd = auction.revealEnd();
        summary.winner = auction.highestBidder();
        summary.winningBid = auction.highestBid();
        summary.owner = domainStorage.ownerOf(tokenID);
        if (summary.finalized && summary.winner == address(0)) {
            summary.winner = summary.owner;
        }
        return summary;
    }

    /// @notice Remove a token ID from the list of ongoing auctions.
    /// @param tokenID The token ID to remove.
    function _removeTokenID(uint256 tokenID) internal {
        uint256 length = auctionTokenIDs.length;
        for (uint256 i = 0; i < length; i++) {
            if (auctionTokenIDs[i] == tokenID) {
                auctionTokenIDs[i] = auctionTokenIDs[length - 1];
                auctionTokenIDs.pop();
                break;
            }
        }
    }

    /// @notice Record a new auction in the host's tracking system.
    /// @param tokenID The token ID of the domain being auctioned.
    /// @param auction The BlindAuction contract instance.
    /// @param beneficiary The address to receive the auction proceeds.
    /// @param commitDuration The duration of the commit phase in seconds.
    /// @param revealDuration The duration of the reveal phase in seconds.
    /// @return auctionAddress The address of the newly created auction contract.
    function _recordAuction(
        uint256 tokenID,
        BlindAuction auction,
        address payable beneficiary,
        uint256 commitDuration,
        uint256 revealDuration
    ) internal returns (address auctionAddress) {
        auctionAddress = address(auction);

        AuctionSummary storage summary = auctionsByID[tokenID];
        bool knownToken = summary.auction != address(0);

        summary.tokenID = tokenID;
        summary.domain = domainStorage.tokenURI(tokenID);
        summary.owner = address(this);
        summary.auction = auctionAddress;
        summary.beneficiary = beneficiary;
        summary.phase = Phase.Commit;
        summary.finalized = false;
        summary.commitEnd = auction.commitEnd();
        summary.revealEnd = auction.revealEnd();
        summary.winner = address(0);
        summary.winningBid = 0;

        if (!knownToken) auctionTokenIDs.push(tokenID);

        emit AuctionCreated(tokenID, summary.domain, auctionAddress, beneficiary, commitDuration, revealDuration);
    }
}
