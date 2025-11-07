import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";

async function reverseResolve(owner) {
    const { auctionHost } = await connectToHost();
    const domains = await auctionHost.reverseResolve(owner);
    return domains;
}

async function renderDomains(domains) {
    const resultsDiv = document.getElementById("reverse-resolution-result");
    resultsDiv.innerHTML = "";

    if (domains.length === 0) {
        resultsDiv.textContent = "No domains found for this address.";
        return;
    }

    const ul = document.createElement("ul");
    domains.forEach(domain => {
        const li = document.createElement("li");
        li.textContent = domain;
        ul.appendChild(li);
    });
    resultsDiv.appendChild(ul);
}

document.addEventListener("DOMContentLoaded", async () => {
    const addressInput = document.getElementById("reverse-owner-input");
    const resolveButton = document.getElementById("reverse-resolve-button");

    resolveButton.addEventListener("click", async () => {
        const ownerAddress = addressInput.value.trim();
        if (ownerAddress === "") {
            alert("Please enter an owner address.");
            return;
        }

        try {
            const domains = await reverseResolve(ownerAddress);
            await renderDomains(domains);
        } catch (error) {
            console.error("Error during reverse resolution:", error);
            const resultsDiv = document.getElementById("reverse-resolution-results");
            resultsDiv.innerHTML = "<strong>Error:</strong> Reverse resolving address failed.";
        }
    });
});