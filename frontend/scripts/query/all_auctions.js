import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";


async function allAuctionsQuery() {
    const { auctionHost } = await connectToHost();
    const allAuctions = await auctionHost.listAllAuctions();
    console.log("All Auctions:", allAuctions);
    return allAuctions;
}


function getTime(timestamp) {
    const date = new Date(Number(timestamp) * 1000);
    return date.toLocaleString();
}


function renderAuction(auction) {
    const listItem = document.createElement("div");
    listItem.innerHTML = "";
    listItem.innerHTML += `<hr/>`;
    listItem.innerHTML += `<strong>Auction for Token ID:</strong> ${auction.tokenID} <br/>`;
    listItem.innerHTML += `<strong>Auction Address:</strong> ${auction.auction} <br/>`;
    listItem.innerHTML += `<strong>Domain:</strong> ${auction.domain} <br/>`;
    listItem.innerHTML += `<strong>Owner:</strong> ${auction.owner} <br/>`;
    listItem.innerHTML += `<strong>Phase:</strong> ${auction.phase} <br/>`;
    listItem.innerHTML += `<strong>Finalized:</strong> ${auction.finalized} <br/>`;
    listItem.innerHTML += `<strong>Commit End Time:</strong> ${getTime(auction.commitEnd)} <br/>`;
    listItem.innerHTML += `<strong>Reveal End Time:</strong> ${getTime(auction.revealEnd)} <br/>`;
    listItem.innerHTML += `<strong>Winner:</strong> ${auction.winner} <br/>`;
    listItem.innerHTML += `<strong>Winning Bid:</strong> ${ethers.formatEther(auction.winningBid)} ETH <br/>`;
    listItem.innerHTML += `<hr/>`;

    return listItem;
}

document.addEventListener("DOMContentLoaded", async () => {
    const auctions = await allAuctionsQuery();
    const auctionList = document.getElementById("all-auctions-anchor");

    if (auctions.length === 0) {
        auctionList.innerHTML = "<p>No auctions found.</p>";
        return;
    }

    auctionList.innerHTML = "";
    auctions.forEach(auction => {
        const auctionItem = renderAuction(auction);
        auctionList.appendChild(auctionItem);
    });
});
