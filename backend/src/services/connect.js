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
let provider; // connect to blockchain provider

function getProvider(privateKey = null) {
    let signer;
    const hasWindow = typeof window !== "undefined" && window.ethereum;

    if (provider) {
        console.log("Provider and signer already initialized");
    }


    if (!hasWindow) {
        console.log("No window.ethereum found. Initializing provider and signer for backend");

        if (!provider) provider = new JsonRpcProvider(env.RPC_URL);
        if (!privateKey) privateKey = env.WALLET_PRIVATE_KEY; // set a default key
        signer = new Wallet(privateKey, provider);
    } else {
        console.log("window.ethereum found. Initializing provider and signer for frontend");

        if (!provider) provider = new BrowserProvider(window.ethereum);
        signer = provider.getSigner();
    }

    return { provider, signer };
}

/**
 * Ensure connection to AuctionHost contract
 * @returns {Object} An object containing the provider and `AuctionHost` instance.
 */
function connectToAuctionHost(privateKey = null) {
    const { provider, signer } = getProvider(privateKey);
    let auctionHost;

    if (!auctionHost) {
        const abiPath = env.CONTRACT_ABI_PATH; // guaranteed to exist
        if (!existsSync(abiPath)) {
            throw new Error("AuctionHost ABI not found. Run `yarn compile` first.");
        }

        const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
        if (!env.AUCTION_HOST_ADDRESS) {
            throw new Error("AUCTION_HOST_ADDRESS is missing in backend/.env");
        }

        const runner = signer ?? provider;
        auctionHost = new Contract(env.AUCTION_HOST_ADDRESS, abi, runner);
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
function connectToAuction(address, privateKey = null) {
    const { provider, signer } = getProvider(privateKey);
    console.log(`Signer address: ${signer.getAddress()}`);

    let auctionContract;
    const abiPath = env.AUCTION_CONTRACT_PATH; // guaranteed to exist
    if (!existsSync(abiPath)) {
        throw new Error("BlindAuction ABI not found. Run `yarn compile` first.");
    }

    const abi = JSON.parse(readFileSync(abiPath, "utf-8"));
    const runner = signer ?? provider;
    auctionContract = new Contract(address, abi, runner);

    return { provider, auctionContract };
}

// Exporting for use in other modules
export { connectToAuctionHost, connectToAuction, env, getProvider };