import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { parseEther, solidityPackedKeccak256, toUtf8Bytes, zeroPadValue } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";

function toBigNumberish(value, label) {
    if (typeof value === "bigint") return value;
    if (typeof value === "number") return BigInt(value);
    if (typeof value === "string" && value.length > 0) return BigInt(value);
    throw new Error(`Invalid ${label} value`);
}

async function finalize(tokenID) {
    const { auctionHost } = await connectToHost();

    try {
        const finalizeFn = auctionHost["finalizeAuction(uint256)"];
        const token = toBigNumberish(tokenID, "tokenID");
        const tx = await finalizeFn(token);
        await tx.wait();
        console.log("Auction finalized successfully:", tokenID );
    } catch (error) {
        console.error("Error finalizing auction:", error, { tokenID });
        throw error;
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    const finalizeButton = document.getElementById("finalize-auction-button");
    console.log(finalizeButton);

    finalizeButton.addEventListener("click", async () => {
        console.log("Finalize button clicked.");
        const finalizeOutput = document.getElementById("finalize-output");
        const tokenID = document.getElementById("finalize-auction-input").value.trim();

        try {
            await finalize(tokenID);
            finalizeOutput.innerText = `Auction with TokenID ${tokenID} finalized successfully.`;
        } catch (error) {
            finalizeOutput.innerText = `Error finalizing auction with TokenID ${tokenID}: ${error.message}`;
        }
    });
});