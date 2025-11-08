// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {AuctionHost} from "../src/Host.sol";
import {DomainStorage} from "../src/Storage.sol";
import {AuctionHistory} from "../src/History.sol";

contract AuctionHostScript is Script {
    AuctionHost public host;

    function setUp() public {}

    function run() public {
        vm.startBroadcast();
        DomainStorage domainStorage = new DomainStorage();
        AuctionHistory auctionHistory = new AuctionHistory();
        host = new AuctionHost(domainStorage, auctionHistory);
        auctionHistory.transferHost(address(host));
        vm.stopBroadcast();
    }
}

contract InitializedAuctionHostScript is Script {
    AuctionHost public host;
    string[] public domains;

    function setUp() public {
        domains.push("example1");
        domains.push("example2");
        domains.push("example3");
    }

    function run() public {
        vm.startBroadcast();

        DomainStorage domainStorage = new DomainStorage();
        AuctionHistory auctionHistory = new AuctionHistory();
        host = new AuctionHost(domainStorage, auctionHistory);
        auctionHistory.transferHost(address(host));

        for (uint256 i = 0; i < domains.length; i++) {
            host.declareDomain(domains[i]);
            host.createAuctionFor(payable(address(host)), domains[i], 150, 120);
        }

        vm.stopBroadcast();
    }
}
