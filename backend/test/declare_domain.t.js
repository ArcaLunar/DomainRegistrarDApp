import { connectToAuctionHost, getDefaultContext, env } from "../src/services/connect.js";
import { JsonRpcProvider, Wallet, Contract } from "ethers";
import { readFileSync } from "fs";
import { declareDomain, declareDomainFor, createAuctionFor, finalizeAuction } from "../src/services/host.js";

const { provider, signer } = await getDefaultContext();
console.log(`signer address: ${await signer.getAddress()}`);

const auctionHost = new Contract(
    env.AUCTION_HOST_ADDRESS,
    JSON.parse(readFileSync(env.AUCTION_HOST_ABI_PATH)),
    signer
);
var receiver = "0x23618e81E3f5cdF7f54C3d65f7FBc0aBf5B21E8f";
await auctionHost.declareDomainFor(receiver, "example5.ntu");