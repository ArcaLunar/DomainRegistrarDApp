// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {AuctionSummary} from "./utils/Summary.sol";
import {BlindAuction} from "./Auction.sol";
import {DomainStorage} from "./Storage.sol";
import {AuctionHost} from "./Host.sol";
import {Phase} from "./utils/Structures.sol";

contract AuctionHistory {
    mapping(uint256 => AuctionSummary) public auctionsByID; // tokenID => summary of ongoing auction
    uint256[] public auctionTokenIDs; // list of tokenIDs with ongoing auctions
    AuctionSummary[] public allAuctions;
    address payable public hostAddress;

    /* ========== EVENTS ========== */

    event HostTransferred(address indexed previousHost, address indexed newHost);

    /* ========== MODIFIERS ========== */
    modifier onlyHost() {
        require(msg.sender == hostAddress, "Only the host can call this function");
        _;
    }

    /* ========== CONSTRUCTOR ========== */
    constructor() {
        hostAddress = payable(msg.sender);
    }

    /* ========== FUNCTIONALITY METHODS ========== */

    /// @notice Upsert an auction in the list of ongoing auctions.
    /// @param tokenID The token ID of the auction to upsert.
    /// @param summary The summary of the auction.
    /// @return existed Whether the auction already existed before the call.
    function upsertAuction(uint256 tokenID, AuctionSummary memory summary) public onlyHost returns (bool existed) {
        existed = auctionsByID[tokenID].auction != address(0);
        auctionsByID[tokenID] = summary;
        if (!existed) auctionTokenIDs.push(tokenID);
    }

    /// @notice Transfer host ownership to a new address.
    /// @param newHost The address of the new host contract.
    function transferHost(address newHost) external onlyHost {
        require(newHost != address(0), "Invalid host address");
        address previous = hostAddress;
        hostAddress = payable(newHost);
        emit HostTransferred(previous, newHost);
    }

    /// @notice Remove an auction from the list of ongoing auctions.
    /// @param tokenID The token ID of the auction to remove.
    function removeAuction(uint256 tokenID) public onlyHost {
        delete(auctionsByID[tokenID]);
        removeTokenID(tokenID);
    }

    /// @notice Record a summary of a (finished) auction.
    /// @param summary The summary of the auction to record.
    function recordAuction(AuctionSummary memory summary) public onlyHost {
        allAuctions.push(summary);
    }

    /// @notice Remove a token ID from the list of ongoing auctions.
    /// @param tokenID The token ID to remove.
    function removeTokenID(uint256 tokenID) public onlyHost {
        uint256 length = auctionTokenIDs.length;
        for (uint256 i = 0; i < length; i++) {
            if (auctionTokenIDs[i] == tokenID) {
                auctionTokenIDs[i] = auctionTokenIDs[length - 1];
                auctionTokenIDs.pop();
                break;
            }
        }
    }

    /// @notice List all auctions ever created. ongoing + finalized
    /// @return summaries An array of AuctionSummary structs for all auctions.
    function listAllAuctions() external view returns (AuctionSummary[] memory) {
        uint256 totalDomains = auctionTokenIDs.length + allAuctions.length;
        AuctionSummary[] memory summaries = new AuctionSummary[](totalDomains);
        for (uint256 i = 0; i < auctionTokenIDs.length; i++) {
            summaries[i] = computeSummary(auctionTokenIDs[i]);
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
            summaries[i] = computeSummary(auctionTokenIDs[i]);
        }
        return summaries;
    }

    /// @notice List all registered domains along with their current owners.
    /// @return domains An array of domain names.
    /// @return owners An array of addresses corresponding to the owners of the domains.
    function listRegisteredDomains() external view returns (string[] memory, address[] memory) {
        DomainStorage domainStorage = AuctionHost(hostAddress).domainStorage();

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
            AuctionSummary memory summary = computeSummary(tokenID);
            if (summary.phase == Phase.Commit || summary.phase == Phase.Reveal) {
                owners[tokenID - 1] = summary.beneficiary;
            }
        }

        return (domains, owners);
    }

    /// @notice Update the auction summary for a given token ID.
    /// @param tokenID The token ID of the domain.
    function computeSummary(uint256 tokenID) public view returns (AuctionSummary memory) {
        AuctionSummary memory summary = auctionsByID[tokenID];
        if (summary.auction == address(0)) return summary;

        BlindAuction auction = BlindAuction(summary.auction);
        summary.phase = auction.getPhase();
        summary.finalized = auction.ended();
        summary.commitEnd = auction.commitEnd();
        summary.revealEnd = auction.revealEnd();
        summary.winner = auction.highestBidder();
        summary.winningBid = auction.highestBid();
        summary.owner = AuctionHost(hostAddress).domainStorage().ownerOf(tokenID);
        if (summary.finalized && summary.winner == address(0)) {
            summary.winner = summary.owner;
        }
        return summary;
    }
}
