import path from "path";
import { fileURLToPath } from "url";
import { existsSync, readFileSync } from "fs";
import { Contract, JsonRpcProvider } from "ethers";
import { loadEnv } from "../config/env.js";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const env = loadEnv(path.join(__dirname, "../../.env"));

/**
 * Initialize connection for display service
 */
let provider; // connect to blockchain provider
let auctionHost; // connect to auction contract

/**
 * Ensure connection to AuctionHost contract
 * @returns {Object} An object containing the provider and `AuctionHost` instance.
 */
function connectToAuction() {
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

// Exporting for use in other modules
export { connectToAuction, provider, auctionHost };