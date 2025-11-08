import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";

async function fetchRegisteredDomains() {
    const { auctionHost } = await connectToHost();
    console.log("Fetching registered domains from auction host:", auctionHost);
    const [domains, owners] = await auctionHost.listRegisteredDomains();
    console.log("Registered Domains:", domains);
    return domains.map((domain, index) => ({
        domain,
        owner: CONFIG.AUCTION_HOST_ADDRESS.toLowerCase() === owners[index].toLowerCase() ? "unregistered" : owners[index]
    }));
}

function displayRegisteredDomains(domains) {
    const anchor = document.getElementById("registered-domain-anchor");
    if (!anchor) return;

    const list = document.createElement("ul");
    domains.forEach(({ domain, owner }) => {
        const listItem = document.createElement("li");
        const divElement = document.createElement("div");
        divElement.innerHTML += `<strong>Domain:</strong> ${domain} <br/>`;
        divElement.innerHTML += `<strong>Owner:</strong> ${owner} <br/>`;
        listItem.appendChild(divElement);
        list.appendChild(listItem);
    });

    anchor.appendChild(list);
}

document.addEventListener("DOMContentLoaded", async () => {
    const domains = await fetchRegisteredDomains();
    displayRegisteredDomains(domains);
});
