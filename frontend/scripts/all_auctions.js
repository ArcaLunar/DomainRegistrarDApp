import { API_BASE } from "./config.js";

async function fetchAllAuctions() {
    const response = await fetch(`${API_BASE}/auctions`);
    if (!response.ok) {
        throw new Error(`Failed to fetch auctions: ${response.status}`);
    }
    const result = await response.json();
    console.log("Fetched auctions:", result);
    return result;
}

document.addEventListener("DOMContentLoaded", async () => {
    const container = document.getElementById("all-auctions-anchor");
    if (!container) return;

    try {
        const auctions = await fetchAllAuctions();
        container.innerHTML = "";

        if(auctions.length == 0) {
            container.textContent = "No auctions found.";
            return;
        }

        auctions.forEach(({ tokenID, domain, auction_address, beneficiary, finalized }) => {
            const item = document.createElement("div");
            item.textContent = `Token ID: ${tokenID}, Domain: ${domain}, Auction Address: ${auction_address}, Beneficiary: ${beneficiary}, Ongoing: ${!finalized}`;
            container.appendChild(item);
        });
    } catch (error) {
        console.error(error);
        container.textContent = "Failed to load auctions.";
    }
});