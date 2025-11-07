import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { parseEther, solidityPackedKeccak256, toUtf8Bytes, zeroPadValue } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";


async function withdrawFromAuction(auctionAddress) {
    const { auctionContract } = await connectToAuction(auctionAddress);
    console.log("Connected to auction:", auctionAddress);

    try {
        const tx = await auctionContract.withdraw();
        await tx.wait();
        console.log("Withdrawal successful from auction:", auctionAddress);
    } catch (error) {
        console.error("Error withdrawing from auction:", error, { auctionAddress });
        throw error;
    }
}


document.addEventListener("DOMContentLoaded", async () => {
    const button = document.getElementById("withdraw-button");

    button.addEventListener("click", async () => {
        console.log("Withdraw button clicked.");
        const withdrawOutput = document.getElementById("withdraw-output");
        const auctionAddress = document.getElementById("withdraw-auction-input").value.trim();

        try {
            await withdrawFromAuction(auctionAddress);
            withdrawOutput.innerText = "Withdrawal successful.";
        } catch (error) {
            withdrawOutput.innerText = `Error: ${error.message}`;
        }
    });
});