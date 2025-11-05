// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./utils/Structures.sol";

contract BlindAuction is ReentrancyGuard {
    /* ========== STATE VARIABLES ========== */

    // tracking bids by bidders' address
    mapping(address => Bid[]) public history;
    // track bidders
    address[] private bidders;
    // tracking pending refunds due to overbids
    mapping(address => uint256) public pendingRefunds;
    // beneficiary of the auction
    address payable public beneficiary;
    // current highest bid
    uint256 public highestBid;
    address payable public highestBidder;
    // time information of the auction
    uint256 public auctionStart;
    uint256 public commitEnd;
    uint256 public revealEnd;
    bool public ended;

    /* ========== MODIFIERS ========== */

    /// @notice Check if the current time is within the commit phase.
    modifier duringCommitPhase() {
        require(block.timestamp >= auctionStart && block.timestamp < commitEnd, "Not in commit phase");
        _;
    }

    /// @notice Check if the current time is within the reveal phase.
    modifier duringRevealPhase() {
        require(block.timestamp >= commitEnd && block.timestamp < revealEnd, "Not in reveal phase");
        _;
    }

    /// @notice Check if the current time is after a specific time.
    modifier onlyAfter(uint256 time) {
        require(block.timestamp >= time, "Function called too early");
        _;
    }

    modifier notEnded() {
        require(!ended, "Auction already ended");
        ended = true;
        _;
    }

    modifier revealLengthMatch(RevealedBid[] calldata reveals, address bidder) {
        require(reveals.length == history[bidder].length, "Number of bids to reveal mismatches with bidding history");
        _;
    }

    /// @notice Check if the revealed bid exists in the bidding history.
    modifier revealBidExists(RevealedBid calldata reveal, address bidder) {
        bytes32 computedHash = keccak256(abi.encodePacked(reveal.value, reveal.fake, reveal.secret));
        Bid[] storage bids = history[bidder];
        bool exists = false;
        for (uint256 i = 0; i < bids.length; i++) {
            if (bids[i].blindedBid == computedHash) {
                exists = true;
                break;
            }
        }
        require(exists, "Revealed bid does not exist");
        _;
    }

    /* ========== EVENTS ========== */
    event ReceivedBid(address indexed bidder, bytes32 blindedBid, uint256 deposit);

    /* ========== CONSTRUCTOR ========== */

    constructor(uint256 _biddingTime, uint256 _revealTime, address payable _beneficiary) {
        beneficiary = _beneficiary;
        auctionStart = block.timestamp;
        commitEnd = auctionStart + _biddingTime;
        revealEnd = commitEnd + _revealTime;
        ended = false;

        highestBid = 0;
        highestBidder = payable(address(0));
    }

    /* ========== FUNCTIONALITY METHODS ========== */

    /// @notice Place a blinded bid during the commit phase.
    /// @param _blindedBid The keccak256 hash of the bid details, which is computed at the client side.
    function bid(bytes32 _blindedBid) external payable duringCommitPhase {
        history[msg.sender].push(Bid({blindedBid: _blindedBid, deposit: msg.value}));
        _addBidder(msg.sender);
        emit ReceivedBid(msg.sender, _blindedBid, msg.value);
    }

    /// @notice Reveal all bids during the reveal phase.
    ///     Note: This function will refund some of bids if they are fake or trivially failed.
    ///           The rest will be refunded after the winner is determined.
    ///           This method does not require the order of revealed bids matching that of the committed.
    /// @dev The caller must reveal all their bids in one transaction.
    /// @param reveals An array of revealed bids.
    function revealAll(RevealedBid[] calldata reveals)
        public
        payable
        duringRevealPhase
        revealLengthMatch(reveals, msg.sender)
    {
        uint256 len = reveals.length;
        uint256 refund = 0; // this refund is for fake bids or trivially failed bids.

        for (uint256 i = 0; i < len; i++) {
            refund += _revealOne(reveals[i], msg.sender);
        }

        // send the refund
        if (refund > 0) {
            (bool success,) = payable(msg.sender).call{value: refund}("");
            require(success, "Refund transfer failed");
        }
    }

    /// @notice Finish the auction and transfer the highest bid to the beneficiary.
    ///     Note: This method handles the case where this auction fails.
    ///         In addition, in case someone forgets to reveal their bids, this method refunds all unrevealed amount.
    ///         The money transfer to the beneficiary is done in this method.
    /// @return success Whether the auction was successfully finished (i.e. price > 0 and a valid winner)
    function finishAuction() external onlyAfter(revealEnd) notEnded nonReentrant returns (bool) {
        // refund all unrevealed bids
        for (uint256 i = 0; i < bidders.length; i++) {
            address bidder = bidders[i];
            Bid[] storage bids = history[bidder];
            uint256 len = bids.length;
            uint256 refund = 0;

            for (uint256 j = 0; j < len; j++) {
                if (bids[j].blindedBid != bytes32(0)) {
                    refund += bids[j].deposit;
                    bids[j].blindedBid = bytes32(0);
                    bids[j].deposit = 0;
                }
            }

            if (refund > 0) {
                pendingRefunds[bidder] += refund;
            }
        }

        if (highestBidder != address(0)) {
            (bool success,) = beneficiary.call{value: highestBid}("");
            require(success, "Transfer failed");

            return true;
        } else {
            return false; // No valid bids were placed, return
        }
    }

    /// @notice Let bidders withdraw pending refunds.
    function withdraw() public nonReentrant {
        uint256 amount = pendingRefunds[msg.sender];
        if (amount == 0) return;

        // Reset the pending refund before sending to prevent re-entrancy attacks
        pendingRefunds[msg.sender] = 0;

        (bool success,) = payable(msg.sender).call{value: amount}("");
        require(success, "Transfer failed");
    }

    /* ========== VIEW FUNCTIONS ========== */

    function getPhase() external view returns (Phase) {
        if (block.timestamp < commitEnd) {
            return Phase.Commit;
        } else if (block.timestamp < revealEnd) {
            return Phase.Reveal;
        } else {
            return Phase.Ended;
        }
    }

    /* ========== HELPER FUNCTIONS ========== */

    /// @notice Reveal a single bid.
    /// @param reveal The details of the revealed bid.
    /// @param bidder The address of the bidder.
    /// @return refund The amount to be refunded to the bidder.
    function _revealOne(RevealedBid calldata reveal, address bidder)
        internal
        duringRevealPhase
        revealBidExists(reveal, bidder)
        returns (uint256)
    {
        Bid[] storage bids = history[bidder];
        uint256 len = bids.length;
        bytes32 computedHash = keccak256(abi.encodePacked(reveal.value, reveal.fake, reveal.secret));
        uint256 refund = 0; // refund if this one is a fake bid or trivially failed bid.

        for (uint256 i = 0; i < len; i++) {
            if (bids[i].blindedBid != computedHash) continue;

            uint256 deposit = bids[i].deposit;
            refund += deposit;

            if (!reveal.fake && deposit >= reveal.value) {
                if (_placeBid(bidder, reveal.value)) refund -= reveal.value;
            }

            bids[i].blindedBid = bytes32(0); // prevent reuse
            bids[i].deposit = 0;
            break;
        }

        return refund;
    }

    /// @notice Place a bid and see if it's higher than the current highest bid.
    /// @param bidder The address of the bidder.
    /// @param value The value of the bid.
    /// @return success Whether the bid was successfully placed as the highest bid.
    function _placeBid(address bidder, uint256 value) internal returns (bool) {
        if (value <= highestBid) return false;

        // refund the previous highest bidder
        if (highestBidder != address(0)) pendingRefunds[highestBidder] += highestBid;

        highestBid = value;
        highestBidder = payable(bidder);
        return true;
    }

    /// @notice Add a bidder to the bidders list if not already present.
    /// @param bidder The address of the bidder to add.
    function _addBidder(address bidder) internal {
        for (uint256 i = 0; i < bidders.length; i++) {
            if (bidders[i] == bidder) {
                return; // already exists
            }
        }
        bidders.push(bidder);
    }
}
