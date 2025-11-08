import { connectToAuctionHost, getDefaultContext, env } from "../src/services/connect.js";
import { ethers } from "ethers";
import { readFileSync } from "fs";

const { provider, signer } = await getDefaultContext();
const auctionHost = new ethers.Contract(env.AUCTION_HOST_ADDRESS, JSON.parse(readFileSync(env.AUCTION_HOST_ABI_PATH)), signer);
var receiver = "0x23618e81E3f5cdF7f54C3d65f7FBc0aBf5B21E8f";
console.log(await auctionHost.createAuctionFor(receiver, "example6.ntu", 60, 60));
