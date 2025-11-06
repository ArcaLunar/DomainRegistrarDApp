import path from "path";
import { fileURLToPath } from "url";
import { existsSync, readFileSync } from "fs";
import { Contract, JsonRpcProvider } from "ethers";
import { loadEnv } from "../config/env.ts";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const env = loadEnv(path.join(__dirname, "../../.env"));

/**
 * Initialize connection for display service
 */
let provider: JsonRpcProvider; // connect to blockchain provider
let auctionHost: Contract; // connect to auction contract

/**
 * Ensure connection to AuctionHost contract
 * @returns {Object} An object containing the provider and `AuctionHost` instance.
 */
function connectToAuctionHost() {
    if (!provider) provider = new JsonRpcProvider(env.RPC_URL);

    if (!auctionHost) {
        const abiPath = env.CONTRACT_ABI_PATH; // guaranteed to exist
        if (!existsSync(abiPath)) {
            throw new Error("AuctionHost ABI not found. Run `yarn compile` first.");
        }

        const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
        if (!env.AUCTION_HOST_ADDRESS) {
            throw new Error("AUCTION_HOST_ADDRESS is missing in backend/.env");
        }

        auctionHost = new Contract(env.AUCTION_HOST_ADDRESS, abi, provider);
    }

    return { provider, auctionHost };
}

/**
 * Connects to an auction smart contract using the configured provider and ABI.
 *
 * @param address - The on-chain address of the auction contract to connect to.
 * @returns The shared JSON-RPC provider and an instantiated contract interface for the auction.
 * @throws If the compiled auction ABI file cannot be found or read from disk.
 */
function connectToAuction(address: string) {
    if (!provider) provider = new JsonRpcProvider(env.RPC_URL);

    let auctionContract: Contract;
    const abiPath = env.AUCTION_CONTRACT_PATH; // guaranteed to exist
    if (!existsSync(abiPath)) {
        throw new Error("BlindAuction ABI not found. Run `yarn compile` first.");
    }

    const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
    auctionContract = new Contract(address, abi, provider);

    return { provider, auctionContract };
}

// Exporting for use in other modules
export { connectToAuctionHost, connectToAuction };