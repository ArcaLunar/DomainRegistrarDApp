import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";
import { CONFIG } from "./cfg.js";

/**
 * Initializes the provider and signer for the application.
 * @returns {Promise<{ provider: ethers.BrowserProvider, signer: ethers.JsonRpcSigner }>}
 */
async function initializeRunner() {
    const provider = new ethers.BrowserProvider(window.ethereum);
    const signer = await provider.getSigner();
    sessionStorage.setItem('provider', JSON.stringify(provider));
    sessionStorage.setItem('signer', JSON.stringify(signer));
    console.log(`New provider and signer initialized with address ${await signer.getAddress()}`);
    return { provider, signer };
}

async function connectToHost() {
    const { provider, signer } = await initializeRunner();
    // fetch ABI from backend
    const response = await fetch(`${CONFIG.API_BASE}/abi/host`);
    const abi = await response.json();
    console.log("Fetched host ABI: ", abi);
    const hostAddress = CONFIG.AUCTION_HOST_ADDRESS;
    const auctionHost = new ethers.Contract(hostAddress, abi, signer);
    console.log(`Connected to auction host at address ${hostAddress}`);
    return { signer, auctionHost };
}

async function connectToAuction(auctionAddress) {
    const { provider, signer } = await initializeRunner();
    // fetch ABI from backend
    const response = await fetch(`${CONFIG.API_BASE}/abi/auction`);
    const abi = await response.json();
    const auctionContract = new ethers.Contract(auctionAddress, abi, signer);
    return { signer, auctionContract };
}

export { connectToHost, connectToAuction, initializeRunner };