import { commitBid, revealBids } from "../src/services/bid.js";
import { ethers } from "ethers";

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

for(const bid of bids) {
    console.log(await commitBid(auctionAddr, bid.amount, bid.fake, bid.secret));
}