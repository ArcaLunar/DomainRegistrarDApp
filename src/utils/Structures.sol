// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/* ========== AUCTION RELATED DATA STRUCTURES ========== */

/// @notice Different phases of the auction.
enum Phase {
    Commit,
    Reveal,
    Ended
}

/// @notice Single bid.
/// @param blindedBid The keccak256 hash of the bid details.
/// @param deposit The amount of ether deposited with the bid.
struct Bid {
    bytes32 blindedBid;
    uint256 deposit;
}

/// @notice Details of a revealed bid.
/// @param value The actual bid amount.
/// @param fake Whether the bid is fake.
/// @param secret The secret used in the blinded bid.
struct RevealedBid {
    uint256 value;
    bool fake;
    bytes32 secret;
}

