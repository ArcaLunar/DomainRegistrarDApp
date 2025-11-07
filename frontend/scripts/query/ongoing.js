import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";

async function ongoingAuctionsQuery() {
    const { auctionHost } = await connectToHost();
    const ongoingAuctions = await auctionHost.listOngoingAuctions();
    return ongoingAuctions;
}