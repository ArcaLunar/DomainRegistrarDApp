// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {BlindAuction} from "../Auction.sol";
import {Phase} from "./Structures.sol";
import {DomainStorage} from "../Storage.sol";

struct AuctionSummary {
    /// @notice Information about the domain being auctioned
    uint256 tokenID;
    string domain;
    /// @notice Information about the current owner
    address owner;
    /// @notice Information about the auction
    address auction;
    address beneficiary;
    // Status
    Phase phase;
    bool finalized;
    // Timing information for the auction
    uint256 commitEnd;
    uint256 revealEnd;
    // Winning information
    address winner;
    uint256 winningBid;
}

library SummaryFormulator {

    /// @notice Build a summary for a freshly created auction.
    /// @param tokenID The token ID of the domain being auctioned.
    /// @param domainStorage The DomainStorage contract instance.
    /// @param auction The BlindAuction contract instance.
    /// @param beneficiary The address to receive the auction proceeds.
    /// @param host The host contract that manages the auction.
    /// @return summary The summary of the newly created auction.
    function buildSummary(
        uint256 tokenID,
        DomainStorage domainStorage,
        BlindAuction auction,
        address payable beneficiary,
        address host
    ) internal view returns (AuctionSummary memory summary) {
        summary = AuctionSummary({
            tokenID: tokenID,
            domain: domainStorage.tokenURI(tokenID),
            owner: host,
            auction: address(auction),
            beneficiary: beneficiary,
            phase: Phase.Commit,
            finalized: false,
            commitEnd: auction.commitEnd(),
            revealEnd: auction.revealEnd(),
            winner: address(0),
            winningBid: 0
        });
    }
}