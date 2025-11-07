import path from "path";
import { fileURLToPath } from "url";
import { existsSync, readFileSync } from "fs";
import { Contract, JsonRpcProvider, BrowserProvider, Wallet } from "ethers";
import { loadEnv } from "../config/env.js";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const env = loadEnv(path.join(__dirname, "../../.env"));

/**
 * Initialize connection for display service
 */

async function getDefaultContext(privateKey = null) {
    let provider, signer; // connect to blockchain provider
    if (!provider) provider = new JsonRpcProvider(env.RPC_URL);
    if (!privateKey) privateKey = env.WALLET_PRIVATE_KEY; // set a default key
    if (!signer) signer = await provider.getSigner();

    return { provider, signer };
}

/**
 * Ensure connection to AuctionHost contract
 * @returns {Object} An object containing the provider and `AuctionHost` instance.
 */
async function connectToAuctionHost(runner = null, privateKey = null) {
    if (!runner) {
        let { provider, signer } = await getDefaultContext(privateKey);
        runner = signer ?? provider;
    }

    let auctionHost;

    if (!auctionHost) {
        const abiPath = env.AUCTION_HOST_ABI_PATH; // guaranteed to exist
        if (!existsSync(abiPath)) {
            throw new Error("AuctionHost ABI not found. Run `yarn compile` first.");
        }

        const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
        if (!env.AUCTION_HOST_ADDRESS) {
            throw new Error("AUCTION_HOST_ADDRESS is missing in backend/.env");
        }

        auctionHost = new Contract(env.AUCTION_HOST_ADDRESS, abi, runner);
    }

    return { provider, auctionHost };
}

/**
 * Connects to a specific auction smart contract.
 * @param {string} address - The on-chain address of the auction contract to connect to.
 * @param {*} runner - The signer or provider to use for the connection.
 * @param {*} privateKey - The private key to use for the connection (if no runner is provided).
 * @returns {Promise<{ provider: JsonRpcProvider, auctionContract: Contract }>} - The connected provider and auction contract.
 */
async function connectToAuction(address, runner = null, privateKey = null) {
    if (!runner) {
        let { provider, signer } = await getProvider(privateKey);
        runner = signer ?? provider;
    }

    let auctionContract;
    const abiPath = env.AUCTION_CONTRACT_PATH; // guaranteed to exist
    if (!existsSync(abiPath)) {
        throw new Error("BlindAuction ABI not found. Run `yarn compile` first.");
    }

    const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
    auctionContract = new Contract(address, abi, runner);

    return { provider, auctionContract };
}

// Exporting for use in other modules
export { connectToAuctionHost, connectToAuction, env, getDefaultContext };