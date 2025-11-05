// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {BlindAuction} from "../Auction.sol";
import {Phase} from "./Structures.sol";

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

