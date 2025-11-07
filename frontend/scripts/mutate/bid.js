import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { parseEther, solidityPackedKeccak256, toUtf8Bytes, zeroPadValue } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";


function normalizeSecret(secret) {
    if (typeof secret === "string" && secret.startsWith("0x") && secret.length === 66) return secret;
    const bytes = toUtf8Bytes(secret);
    return zeroPadValue(bytes, 32);
}

/**
 * 
 * @param {*} auctionAddress 
 * @param {*} amount 
 * @param {*} fake 
 * @param {*} secret 
 */
async function commitBid(auctionAddress, amount, fake, secret) {
    let bids = sessionStorage.getItem("bids");
    bids = bids ? JSON.parse(bids) : {};
    const { auctionContract } = await connectToAuction(auctionAddress);
    console.log("Connected to auction:", auctionAddress);

    if (!(auctionAddress in bids)) {
        bids[auctionAddress] = [];
    }

    const types = ['uint256', 'bool', 'bytes32'];
    amount = amount.toString();
    const deposit = parseEther(amount);
    secret = normalizeSecret(secret);
    const values = [deposit, fake, secret];
    const bidHash = solidityPackedKeccak256(types, values);

    try {
        console.log("Submitting bid with hash:", bidHash);
        const tx = await auctionContract.bid(bidHash, { value: deposit });
        await tx.wait();
        console.log("Bid committed successfully.");

        // Store the bid locally for later reveal
        bids[auctionAddress].push({ amount, fake, secret });
        sessionStorage.setItem("bids", JSON.stringify(bids));
        console.log("Bid stored locally for reveal.");
    }
    catch (error) {
        console.error("Error committing bid:", error, { auctionAddress, amount, fake, secret });
        throw error;
    }
}


document.addEventListener("DOMContentLoaded", async () => {
    const button = document.getElementById("bid-button");

    button.addEventListener("click", async () => {
        console.log("Bid button clicked.");

        const auctionAddress = document.getElementById("bid-auction-input").value.trim();
        const amount = document.getElementById("bid-amount-input").value.trim();
        const fake = document.getElementById("bid-fake-input").checked;
        const secret = document.getElementById("bid-secret-input").value.trim();

        const output = document.getElementById("bid-output");
        output.textContent = "";

        if (!auctionAddress || !amount || !secret) {
            output.textContent = "Please fill in all fields.";
            return;
        }

        try {
            await commitBid(auctionAddress, amount, fake, secret);
            output.textContent = "Bid committed successfully.";
            console.log("Bid committed:", { auctionAddress, amount, fake, secret });

            document.getElementById("bid-auction-input").value = "";
            document.getElementById("bid-amount-input").value = "";
            document.getElementById("bid-fake-input").checked = false;
            document.getElementById("bid-secret-input").value = "";
        } catch (error) {
            output.textContent = `Error committing bid: ${error.message}`;
        }
    });
});