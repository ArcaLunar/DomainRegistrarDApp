// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import {Script} from "forge-std/Script.sol";
import {AuctionHost} from "../src/Host.sol";

contract AuctionHostScript is Script {
    AuctionHost public host;

    function setUp() public {}
    function run() public {
        vm.startBroadcast();
        host = new AuctionHost();
        vm.stopBroadcast();
    }
}
