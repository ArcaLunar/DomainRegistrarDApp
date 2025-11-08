import { ethers } from "ethers";
import { commitBid, revealBids } from "../src/services/bid.js";
import { connectToAuction } from "../src/services/connect.js";

const auctionAddr = "0xd8058efe0198ae9dD7D563e1b4938Dcbc86A1F81";

const bids = [{
    amount: "1",
    fake: false,
    secret: "mysecret1"
}, {
    amount: "2",
    fake: true,
    secret: "mysecret2"
}];

const { auctionContract } = connectToAuction(auctionAddr);

console.log(await revealBids(auctionAddr, bids));