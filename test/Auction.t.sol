// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test} from "forge-std/Test.sol";
import {BlindAuction} from "../src/Auction.sol";
import {Bid, RevealedBid} from "../src/utils/Structures.sol";

contract AuctionTest is Test {
    BlindAuction auction;
    address payable beneficiary = payable(address(0xBEEF));
    address payable[] bidders;
    mapping(address => RevealedBid[]) reveals;
    uint256 commitDuration = 1 minutes;
    uint256 revealDuration = 1 minutes;

    function setUp() public {
        auction = new BlindAuction(commitDuration, revealDuration, beneficiary);
        vm.deal(address(auction), 0 ether); // Ensure auction starts with 0 balance

        // Initialize bidders
        for (uint256 i = 0; i < 5; i++) {
            bidders.push(payable(address(uint160(0x1000 + i))));
            vm.deal(bidders[i], 10 ether);
        }

        // Let bidders[0] bid 5 ether
        bytes32 blindedBid = keccak256(abi.encodePacked(uint256(5 ether), false, bytes32("secret1")));
        vm.prank(bidders[0]);
        auction.bid{value: 5 ether}(blindedBid);
        reveals[bidders[0]].push(RevealedBid({value: 5 ether, fake: false, secret: bytes32("secret1")}));

        // Let all bid fake bids
        for (uint256 i = 0; i < bidders.length; i++) {
            bytes32 fakeBlindedBid = keccak256(abi.encodePacked(uint256(1 ether), true, bytes32("fakesecret")));
            vm.prank(bidders[i]);
            auction.bid{value: 1 ether}(fakeBlindedBid);
            reveals[bidders[i]].push(RevealedBid({value: 1 ether, fake: true, secret: bytes32("fakesecret")}));
        }
    }

    function test_CheckBids() public {
        (, uint256 deposit0) = auction.history(bidders[0], 0);
        assertEq(deposit0, 5 ether);

        (, uint256 deposit1) = auction.history(bidders[0], 1);
        assertEq(deposit1, 1 ether);

        vm.expectRevert(); // optional sanity: index 2 should revert
        auction.history(bidders[0], 2);
    }

    function test_CheckHashes() public view {
        (bytes32 blinded0,) = auction.history(bidders[0], 0);
        bytes32 expectedHash0 = keccak256(abi.encodePacked(uint256(5 ether), false, bytes32("secret1")));
        assertEq(blinded0, expectedHash0);

        (bytes32 blinded1,) = auction.history(bidders[0], 1);
        bytes32 expectedHash1 = keccak256(abi.encodePacked(uint256(1 ether), true, bytes32("fakesecret")));
        assertEq(blinded1, expectedHash1);
    }

    function test_RevealBeforeRevealPhase() public {
        vm.prank(bidders[0]);
        vm.expectRevert("Not in reveal phase");
        auction.revealAll(reveals[bidders[0]]);
    }

    function test_BidOutsideCommitPhaseReverts() public {
        vm.warp(block.timestamp + commitDuration + 1);
        bytes32 lateBid = keccak256(abi.encodePacked(uint256(2 ether), false, bytes32("late")));
        vm.prank(bidders[1]);
        vm.expectRevert("Not in commit phase");
        auction.bid{value: 2 ether}(lateBid);
    }

    function test_RevealLengthMismatchReverts() public {
        vm.warp(block.timestamp + commitDuration + 1);
        RevealedBid[] memory emptyReveal = new RevealedBid[](0);
        vm.prank(bidders[0]);
        vm.expectRevert("Number of bids to reveal mismatches with bidding history");
        auction.revealAll(emptyReveal);
    }

    function test_RevealNonexistentBidReverts() public {
        vm.warp(block.timestamp + commitDuration + 1);
        RevealedBid[] memory invalidReveal = new RevealedBid[](2);
        invalidReveal[0] = RevealedBid({value: 5 ether, fake: false, secret: bytes32("secret1")});
        invalidReveal[1] = RevealedBid({value: 1 ether, fake: true, secret: bytes32("wrong")});
        vm.prank(bidders[0]);
        vm.expectRevert("Revealed bid does not exist");
        auction.revealAll(invalidReveal);
    }

    function test_RevealDuringRevealPhase() public {
        // Fast forward to reveal phase
        vm.warp(block.timestamp + commitDuration + 1);

        // Reveal bids for all bidders
        for (uint256 i = 0; i < bidders.length; i++) {
            vm.prank(bidders[i]);
            auction.revealAll(reveals[bidders[i]]);
        }

        // Check that the highest bid is updated
        uint256 highestBid = auction.highestBid();
        assertEq(highestBid, 5 ether);
        address highestBidder = auction.highestBidder();
        assertEq(highestBidder, bidders[0]);
    }

    function test_CheckWithdrawals() public {
        // Fast forward to reveal phase
        vm.warp(block.timestamp + commitDuration + 1);

        // Before reveal, record balances
        uint256[] memory balanceBefore = new uint256[](bidders.length);
        uint256[] memory balanceAfter = new uint256[](bidders.length);
        for (uint256 i = 0; i < bidders.length; i++) {
            balanceBefore[i] = bidders[i].balance;
        }

        // Reveal bids for all bidders
        for (uint256 i = 0; i < bidders.length; i++) {
            vm.prank(bidders[i]);
            auction.revealAll(reveals[bidders[i]]);
        }

        // Fast forward to auction end
        vm.warp(block.timestamp + revealDuration + 1);

        // Withdraw funds for all bidders
        for (uint256 i = 0; i < bidders.length; i++) {
            vm.prank(bidders[i]);
            auction.withdraw();
            balanceAfter[i] = bidders[i].balance;
        }

        vm.prank(beneficiary);
        auction.finishAuction();
        vm.prank(beneficiary);
        auction.withdraw();

        // Check balances after withdrawals
        for (uint256 i = 0; i < bidders.length; i++) {
            if (bidders[i] != auction.highestBidder()) {
                // Non-winning bidders should have their deposits refunded
                assertEq(balanceAfter[i] - balanceBefore[i], 1 ether);
            } else {
                // Winning bidder should have lost their bid amount
                assertEq(balanceAfter[i] - balanceBefore[i], 1 ether);
                assertEq(balanceAfter[i], 5 ether);
            }
        }

        // Check beneficiary received the highest bid
        uint256 beneficiaryBalance = beneficiary.balance;
        assertEq(beneficiaryBalance, 5 ether);
    }

    function test_FinishAuctionTooEarlyReverts() public {
        vm.expectRevert("Function called too early");
        auction.finishAuction();
    }

    function test_WithdrawWithoutPendingDoesNothing() public {
        uint256 beforeBalance = bidders[1].balance;
        vm.prank(bidders[1]);
        auction.withdraw();
        assertEq(bidders[1].balance, beforeBalance);
    }

    function test_FinishAuctionWithoutBidsReturnsFalse() public {
        BlindAuction emptyAuction = new BlindAuction(commitDuration, revealDuration, beneficiary);
        vm.warp(block.timestamp + commitDuration + revealDuration + 2);
        bool finished = emptyAuction.finishAuction();
        assertFalse(finished);
        assertEq(beneficiary.balance, 0 ether);
    }

    function test_FinishAuctionCannotRunTwice() public {
        // enter reveal phase and process reveals
        vm.warp(block.timestamp + commitDuration + 1);
        for (uint256 i = 0; i < bidders.length; i++) {
            vm.prank(bidders[i]);
            auction.revealAll(reveals[bidders[i]]);
        }

        vm.warp(block.timestamp + revealDuration + 1);
        bool finished = auction.finishAuction();
        assertTrue(finished);

        vm.expectRevert("Auction already ended");
        auction.finishAuction();
    }

    function test_PendingRefundsAfterBeingOutbid() public {
        bytes32 bidder1RealHash = keccak256(abi.encodePacked(uint256(4 ether), false, bytes32("secret2")));
        vm.prank(bidders[1]);
        auction.bid{value: 4 ether}(bidder1RealHash);

        vm.warp(block.timestamp + commitDuration + 1);

        RevealedBid[] memory bidder1Reveals = new RevealedBid[](2);
        bidder1Reveals[0] = RevealedBid({value: 4 ether, fake: false, secret: bytes32("secret2")});
        bidder1Reveals[1] = RevealedBid({value: 1 ether, fake: true, secret: bytes32("fakesecret")});
        vm.prank(bidders[1]);
        auction.revealAll(bidder1Reveals);

        for (uint256 i = 2; i < bidders.length; i++) {
            vm.prank(bidders[i]);
            auction.revealAll(reveals[bidders[i]]);
        }

        vm.prank(bidders[0]);
        auction.revealAll(reveals[bidders[0]]);

        uint256 pending = auction.pendingRefunds(bidders[1]);
        assertEq(pending, 4 ether);

        uint256 balanceBefore = bidders[1].balance;
        vm.prank(bidders[1]);
        auction.withdraw();
        assertEq(bidders[1].balance, balanceBefore + pending);
        assertEq(auction.pendingRefunds(bidders[1]), 0);
    }
}
