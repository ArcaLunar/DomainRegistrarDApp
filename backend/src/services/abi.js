import { readFileSync } from "fs";
import { env } from "./connect.js";

async function getAuctionHostABI() {
    const abiPath = env.AUCTION_HOST_ABI_PATH;
    const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
    return abi;
}

async function getAuctionABI() {
    const abiPath = env.AUCTION_CONTRACT_ABI_PATH;
    const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
    return abi;
}

export { getAuctionHostABI, getAuctionABI };