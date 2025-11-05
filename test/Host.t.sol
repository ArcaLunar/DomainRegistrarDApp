// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Test} from "forge-std/Test.sol";
import {AuctionHost} from "../src/Host.sol";
import {DomainStorage} from "../src/Storage.sol";
import {BlindAuction} from "../src/Auction.sol";
import {AuctionSummary} from "../src/utils/Summary.sol";
import {Phase, RevealedBid} from "../src/utils/Structures.sol";
import {AuctionHistory} from "../src/History.sol";

contract HostTest is Test {
    AuctionHost host;
    DomainStorage domainStorage;
    AuctionHistory auctionHistory;
    address payable constant BENEFICIARY = payable(address(0xBEEF));
    address payable constant OTHER_BENEFICIARY = payable(address(0xCAFE));
    address constant BIDDER_ONE = address(0xAAA1);
    address constant BIDDER_TWO = address(0xAAA2);
    uint256 constant COMMIT_DURATION = 60;
    uint256 constant REVEAL_DURATION = 60;

    function setUp() public {
        domainStorage = new DomainStorage();
        auctionHistory = new AuctionHistory();
        host = new AuctionHost(domainStorage, auctionHistory);
        auctionHistory.transferHost(address(host));
    }

    function test_AdminCanDeclareDomain() public {
        uint256 tokenID = host.declareDomain("example");
        assertEq(domainStorage.ownerOf(tokenID), address(host));
        assertEq(domainStorage.tokenURI(tokenID), "example.ntu");
    }

    function test_DeclareDomainTwiceReturnsSameTokenID() public {
        uint256 first = host.declareDomain("Example");
        uint256 second = host.declareDomain("example");
        assertEq(first, second);
        assertEq(domainStorage.ownerOf(first), address(host));
    }

    function test_DeclareDomainForAssignsOwner() public {
        uint256 tokenID = host.declareDomainFor(BENEFICIARY, "student");
        assertEq(domainStorage.ownerOf(tokenID), BENEFICIARY);
        assertEq(domainStorage.tokenURI(tokenID), "student.ntu");
    }

    function test_DeclareDomainForZeroAddressReverts() public {
        vm.expectRevert("Invalid address!");
        host.declareDomainFor(address(0), "void");
    }

    function test_NonAdminCannotDeclareDomain() public {
        vm.startPrank(address(0xABCD));
        vm.expectRevert("Not authorized");
        host.declareDomain("notallowed");
        vm.stopPrank();
    }

    function test_NonAdminCannotDeclareDomainFor() public {
        vm.prank(address(0xABCD));
        vm.expectRevert("Not authorized");
        host.declareDomainFor(BENEFICIARY, "forbidden");
    }

    function test_CreateAuctionRequiresRegisteredDomain() public {
        vm.expectRevert("Domain not registered");
        host.createAuctionFor(BENEFICIARY, "unknown", COMMIT_DURATION, REVEAL_DURATION);
    }

    function test_CreateAuctionRequiresBeneficiaryOwnsDomain() public {
        host.declareDomain("stored");
        vm.expectRevert("Address is not the owner of the domain");
        host.createAuctionFor(BENEFICIARY, "stored", COMMIT_DURATION, REVEAL_DURATION);
    }

    function test_CreateAuctionRequiresPositiveDurations() public {
        host.declareDomainFor(BENEFICIARY, "timed");
        vm.expectRevert("Duration must be greater than zero");
        host.createAuctionFor(BENEFICIARY, "timed", 0, REVEAL_DURATION);
    }

    function test_CreateAuctionTransfersDomainAndStoresSummary() public {
        host.declareDomainFor(BENEFICIARY, "auction");
        (uint256 tokenID, address auctionAddr) =
            host.createAuctionFor(BENEFICIARY, "auction", COMMIT_DURATION, REVEAL_DURATION);

        assertEq(domainStorage.ownerOf(tokenID), address(host));
        AuctionSummary[] memory summaries = host.listAllAuctions();
        assertEq(summaries.length, 1);
        AuctionSummary memory summary = summaries[0];
        assertEq(summary.tokenID, tokenID);
        assertEq(summary.domain, "auction.ntu");
        assertEq(summary.owner, address(host));
        assertEq(summary.beneficiary, BENEFICIARY);
        assertEq(uint256(summary.phase), uint256(Phase.Commit));
        assertEq(summary.auction, auctionAddr);
        assertFalse(summary.finalized);
    }

    function test_CreateAuctionPreventsConcurrentAuction() public {
        host.declareDomainFor(BENEFICIARY, "duplicate");
        host.createAuctionFor(BENEFICIARY, "duplicate", COMMIT_DURATION, REVEAL_DURATION);

        vm.expectRevert("Domain is already being auctioned");
        host.createAuctionFor(BENEFICIARY, "duplicate", COMMIT_DURATION, REVEAL_DURATION);
    }

    function test_ListRegisteredDomainsShowsBeneficiaryDuringAuction() public {
        host.declareDomainFor(BENEFICIARY, "listing");
        host.createAuctionFor(BENEFICIARY, "listing", COMMIT_DURATION, REVEAL_DURATION);

        (string[] memory domains, address[] memory owners) = host.listRegisteredDomains();
        assertEq(domains.length, 1);
        assertEq(domains[0], "listing.ntu");
        assertEq(owners[0], BENEFICIARY);
    }

    function test_ListAllAuctionsReflectsPhaseTransitions() public {
        host.declareDomainFor(BENEFICIARY, "phase");
        (uint256 tokenID,) = host.createAuctionFor(BENEFICIARY, "phase", COMMIT_DURATION, REVEAL_DURATION);
        uint256 start = block.timestamp;

        AuctionSummary memory commitSummary = host.listAllAuctions()[0];
        assertEq(uint256(commitSummary.phase), uint256(Phase.Commit));

        vm.warp(start + COMMIT_DURATION + 1);
        AuctionSummary memory revealSummary = host.listAllAuctions()[0];
        assertEq(uint256(revealSummary.phase), uint256(Phase.Reveal));

        vm.warp(start + COMMIT_DURATION + REVEAL_DURATION + 2);
        AuctionSummary memory endedSummary = host.listAllAuctions()[0];
        assertEq(uint256(endedSummary.phase), uint256(Phase.Ended));
        assertEq(endedSummary.tokenID, tokenID);
    }

    function test_FinalizeAuctionBeforeEndReverts() public {
        host.declareDomainFor(BENEFICIARY, "early");
        host.createAuctionFor(BENEFICIARY, "early", COMMIT_DURATION, REVEAL_DURATION);

        vm.expectRevert("Auction is not yet ended");
        host.finalizeAuction(1);
    }

    function test_FinalizeAuctionWithoutAuctionReverts() public {
        vm.expectRevert("No auction found for this tokenID");
        host.finalizeAuction(uint256(42));
    }

    function test_FinalizeAuctionNoValidBidsReturnsDomain() public {
        host.declareDomainFor(BENEFICIARY, "nobids");
        (uint256 tokenID, address auctionAddr) =
            host.createAuctionFor(BENEFICIARY, "nobids", COMMIT_DURATION, REVEAL_DURATION);
        uint256 start = block.timestamp;

        vm.warp(start + COMMIT_DURATION + REVEAL_DURATION + 2);
        AuctionSummary memory summary = host.finalizeAuction(tokenID);
        assertTrue(summary.finalized);
        assertEq(summary.owner, BENEFICIARY);
        assertEq(summary.winningBid, 0);
        assertEq(summary.winner, BENEFICIARY);
        assertEq(summary.auction, auctionAddr);

        assertEq(domainStorage.ownerOf(tokenID), BENEFICIARY);
        AuctionSummary[] memory summaries = host.listOngoingAuctions();
        assertEq(summaries.length, 0);
    }

    function test_FinalizeAuctionWithWinnerTransfersDomain() public {
        host.declareDomainFor(BENEFICIARY, "winner");
        (uint256 tokenID, address auctionAddr) =
            host.createAuctionFor(BENEFICIARY, "winner", COMMIT_DURATION, REVEAL_DURATION);

        BlindAuction auction = BlindAuction(auctionAddr);
        vm.deal(BIDDER_ONE, 10 ether);
        vm.deal(BIDDER_TWO, 10 ether);
        uint256 start = block.timestamp;

        bytes32 hashOne = keccak256(abi.encodePacked(uint256(5 ether), false, bytes32("secret1")));
        vm.prank(BIDDER_ONE);
        auction.bid{value: 5 ether}(hashOne);

        bytes32 hashTwo = keccak256(abi.encodePacked(uint256(3 ether), false, bytes32("secret2")));
        vm.prank(BIDDER_TWO);
        auction.bid{value: 3 ether}(hashTwo);

        vm.warp(start + COMMIT_DURATION + 1);
        RevealedBid[] memory revealOne = new RevealedBid[](1);
        revealOne[0] = RevealedBid({value: 5 ether, fake: false, secret: bytes32("secret1")});
        vm.prank(BIDDER_ONE);
        auction.revealAll(revealOne);

        RevealedBid[] memory revealTwo = new RevealedBid[](1);
        revealTwo[0] = RevealedBid({value: 3 ether, fake: false, secret: bytes32("secret2")});
        vm.prank(BIDDER_TWO);
        auction.revealAll(revealTwo);

        vm.warp(start + COMMIT_DURATION + REVEAL_DURATION + 2);
        uint256 beneficiaryBalanceBefore = BENEFICIARY.balance;
        AuctionSummary memory summary = host.finalizeAuction(tokenID);

        assertTrue(summary.finalized);
        assertEq(summary.owner, BIDDER_ONE);
        assertEq(summary.winningBid, 5 ether);
        assertEq(summary.winner, BIDDER_ONE);
        assertEq(uint256(summary.phase), uint256(Phase.Ended));

        assertEq(domainStorage.ownerOf(tokenID), BIDDER_ONE);
        assertEq(BENEFICIARY.balance - beneficiaryBalanceBefore, 5 ether);

        AuctionSummary[] memory summaries = host.listOngoingAuctions();
        assertEq(summaries.length, 0);
    }

    function test_FinalizeAuctionByDomainName() public {
        host.declareDomainFor(BENEFICIARY, "name");
        (uint256 tokenID,) = host.createAuctionFor(BENEFICIARY, "name", COMMIT_DURATION, REVEAL_DURATION);
        uint256 start = block.timestamp;

        vm.warp(start + COMMIT_DURATION + REVEAL_DURATION + 2);
        host.finalizeAuction("name");

        assertEq(domainStorage.ownerOf(tokenID), BENEFICIARY);
        AuctionSummary[] memory summaries = host.listOngoingAuctions();
        assertEq(summaries.length, 0);
    }

    function test_ReAuctionAfterFinalizationIsAllowed() public {
        host.declareDomainFor(BENEFICIARY, "relaunch");
        (uint256 tokenID, address firstAuction) =
            host.createAuctionFor(BENEFICIARY, "relaunch", COMMIT_DURATION, REVEAL_DURATION);

        uint256 start = block.timestamp;
        vm.warp(start + COMMIT_DURATION + REVEAL_DURATION + 2);
        host.finalizeAuction(tokenID);

        assertEq(domainStorage.ownerOf(tokenID), BENEFICIARY);

        (, address secondAuction) = host.createAuctionFor(BENEFICIARY, "relaunch", COMMIT_DURATION, REVEAL_DURATION);

        assertTrue(secondAuction != firstAuction);
        AuctionSummary memory summary = host.listAllAuctions()[0];
        assertEq(summary.domain, "relaunch.ntu");
        assertFalse(summary.finalized);
        assertEq(summary.auction, secondAuction);
        assertEq(uint256(summary.phase), uint256(Phase.Commit));
    }

    function test_ListRegisteredDomainsAfterFinalizationShowsWinner() public {
        host.declareDomainFor(BENEFICIARY, "records");
        (uint256 tokenID, address auctionAddr) =
            host.createAuctionFor(BENEFICIARY, "records", COMMIT_DURATION, REVEAL_DURATION);

        BlindAuction auction = BlindAuction(auctionAddr);
        vm.deal(BIDDER_ONE, 10 ether);
        bytes32 hashOne = keccak256(abi.encodePacked(uint256(2 ether), false, bytes32("s")));
        vm.prank(BIDDER_ONE);
        auction.bid{value: 2 ether}(hashOne);

        uint256 start = block.timestamp;
        vm.warp(start + COMMIT_DURATION + 1);
        RevealedBid[] memory revealOne = new RevealedBid[](1);
        revealOne[0] = RevealedBid({value: 2 ether, fake: false, secret: bytes32("s")});
        vm.prank(BIDDER_ONE);
        auction.revealAll(revealOne);

        vm.warp(start + COMMIT_DURATION + REVEAL_DURATION + 2);
        host.finalizeAuction(tokenID);

        (string[] memory domains, address[] memory owners) = host.listRegisteredDomains();
        assertEq(domains[0], "records.ntu");
        assertEq(owners[0], BIDDER_ONE);
    }

    function test_ResolveAndReverseResolveProxy() public {
        host.declareDomainFor(BENEFICIARY, "resolver");
        assertEq(host.resolve("resolver"), BENEFICIARY);

        string[] memory reverse = host.reverseResolve(BENEFICIARY);
        assertEq(reverse.length, 1);
        assertEq(reverse[0], "resolver.ntu");
    }
}
