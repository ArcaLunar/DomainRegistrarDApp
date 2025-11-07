import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { parseEther, solidityPackedKeccak256, toUtf8Bytes, zeroPadValue } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";


function getBids(auctionAddress) {
    let bids = sessionStorage.getItem("bids");
    bids = bids ? JSON.parse(bids) : {};
    if (!(auctionAddress in bids)) {
        return [];
    }
    bids = bids[auctionAddress].map(
        ({ amount, fake, secret }) => ({
            value: parseEther(amount.toString()),
            fake,
            secret,
        })
    );
    return bids;
}

function removeBids(auctionAddress) {
    let bids = sessionStorage.getItem("bids");
    bids = bids ? JSON.parse(bids) : {};
    if (auctionAddress in bids) {
        delete bids[auctionAddress];
        sessionStorage.setItem("bids", JSON.stringify(bids));
    }
}

async function revealBids(auctionAddress) {
    const { auctionContract } = await connectToAuction(auctionAddress);
    console.log("Connected to auction:", auctionAddress);

    const bids = getBids(auctionAddress);
    if (bids.length === 0) {
        console.log("No bids to reveal.");
        return;
    }

    try {
        await auctionContract.revealAll(bids);
        console.log("Bids revealed successfully.");
        removeBids(auctionAddress);
    } catch (error) {
        console.error("Error revealing bids:", error, { auctionAddress, bids });
        throw error;
    }
}


document.addEventListener("DOMContentLoaded", async () => {
    const button = document.getElementById("reveal-bids-button");

    button.addEventListener("click", async () => {
        console.log("Reveal button clicked.");
        const revealOutput = document.getElementById("reveal-output");
        const auctionAddress = document.getElementById("reveal-auction-input").value.trim();

        try {
            await revealBids(auctionAddress);
            revealOutput.textContent = "Bids revealed successfully.";
        } catch (error) {
            revealOutput.textContent = `Error revealing bids: ${error.message}`;
            console.error("Error in reveal button handler:", error);
        }
    });
});