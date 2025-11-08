import { connectToAuctionHost, getDefaultContext, env } from "../src/services/connect.js";
import { ethers } from "ethers";
import { readFileSync } from "fs";

const { provider, signer } = await getDefaultContext();
const auctionHost = new ethers.Contract(env.AUCTION_HOST_ADDRESS, JSON.parse(readFileSync(env.AUCTION_HOST_ABI_PATH)), signer);
const finalizeFn = auctionHost["finalizeAuction(uint256)"];

const tokenID = 4;
await finalizeFn(tokenID);