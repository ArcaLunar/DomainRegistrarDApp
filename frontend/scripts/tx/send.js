import { CONFIG } from "../cfg.js";
import { initializeRunner, connectToHost, connectToAuction } from "../connect.js";
import { ethers } from "https://cdn.jsdelivr.net/npm/ethers@6.13.4/dist/ethers.min.js";

async function sendTo(domain, amount) {
    console.log(`Sending ${amount} ETH to the owner of domain: ${domain}`);
    const { signer, auctionHost } = await connectToHost();
    console.log(`signer address: ${await signer.getAddress()}`);
    const target_address = await auctionHost.resolve(domain);
    if (target_address.toLowerCase() === CONFIG.AUCTION_HOST_ADDRESS.toLowerCase()) {
        throw new Error("Domain is still controlled by the host contract; cannot transfer directly.");
    }
    // Prepare the transaction to send Ether to the domain owner
    const tx = await signer.sendTransaction({
        to: target_address,
        value: ethers.parseEther(amount)
    });
    console.log(tx);
    // Wait for the transaction to be mined
    await tx.wait();
}

document.addEventListener("DOMContentLoaded", async () => {
    const domainInput = document.getElementById("send-domain-input");
    const amountInput = document.getElementById("send-amount-input");
    const sendButton = document.getElementById("send-ethers-button");
    const resultDiv = document.getElementById("send-ethers-output");

    sendButton.addEventListener("click", async () => {
        const domain = domainInput.value.trim();
        const amount = amountInput.value.trim();
        if (domain === "" || amount === "") {
            resultDiv.textContent = "Please enter both a domain name and an amount.";
            return;
        }

        try {
            await sendTo(domain, amount);
            resultDiv.innerHTML = `<strong>Success:</strong> Sent ${amount} ETH to the owner of ${domain}.`;
        } catch (error) {
            console.error("Error during sending Ether:", error);
            const message = error?.message ?? "Sending Ether failed.";
            resultDiv.innerHTML = `<strong>Error:</strong> ${message}`;
        }
    });
});