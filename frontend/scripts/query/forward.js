import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";

async function forwardResolve(domain) {
    const { auctionHost } = await connectToHost();
    const owner = await auctionHost.resolve(domain);
    return owner;
}

document.addEventListener("DOMContentLoaded", async () => {
    const domainInput = document.getElementById("forward-domain-input");
    const resolveButton = document.getElementById("forward-resolve-button");
    const resultDiv = document.getElementById("forward-resolution-result");

    resolveButton.addEventListener("click", async () => {
        const domain = domainInput.value.trim();
        if (domain === "") {
            resultDiv.textContent = "Please enter a domain name.";
            return;
        }

        try {
            const ownerAddress = await forwardResolve(domain);
            resultDiv.innerHTML = `<strong>Owner Address:</strong> ${ownerAddress}`;
        } catch (error) {
            console.error("Error during forward resolution:", error);
            resultDiv.innerHTML = "<strong>Error:</strong> Resolving domain failed.";
        }
    });
});