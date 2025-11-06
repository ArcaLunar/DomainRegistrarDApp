import { connectToAuction } from "./connect.js";
import { parseEther, solidityPackedKeccak256, toUtf8Bytes, zeroPadValue } from "ethers";

/**
 * Normalize the secret input to a 32-byte value.
 * @param {*} secret The string or bytes input secret
 * @returns {string} The normalized 32-byte secret
 */
function normalizeSecret(secret) {
    if (typeof secret === "string" && secret.startsWith("0x") && secret.length === 66) return secret;
    const bytes = toUtf8Bytes(secret);
    return zeroPadValue(bytes, 32);
}

/**
 * Commits a bid to the auction.
 * @param {*} auctionAddress address of the auction contract
 * @param {*} amount bid amount in ether
 * @param {*} fake whether the bid is fake
 * @param {*} secret the secret string or bytes
 * @returns 
 */
async function commitBid(auctionAddress, amount, fake, secret) {
    const { auctionContract } = connectToAuction(auctionAddress);

    const types = ['uint256', 'bool', 'bytes32'];
    const deposit = parseEther(amount.toString());
    const values = [deposit, fake, normalizeSecret(secret)];
    const bidHash = solidityPackedKeccak256(types, values);

    const tx = await auctionContract.bid(bidHash, { value: deposit });
    return await tx.wait();
}

/**
 * Reveals all bids to the auction.
 * @param {*} auctionAddress address of the auction contract
 * @param {*} bids array of bid objects with amount, fake, and secret
 * @returns 
 */
async function revealBids(auctionAddress, bids) {
    const { auctionContract } = connectToAuction(auctionAddress);

    const formatted = bids.map(({ amount, fake, secret }) => ({
        value: parseEther(amount.toString()),
        fake: Boolean(fake),
        secret: normalizeSecret(secret),
    }));

    const tx = await auctionContract.revealAll(formatted);
    return await tx.wait();
}

/**
 * Withdraws the user's refund from the auction.
 * @param {*} auctionAddress address of the auction contract
 * @returns 
 */
async function withdrawRefund(auctionAddress) {
    const { auctionContract } = connectToAuction(auctionAddress);
    const tx = await auctionContract.withdraw();
    return await tx.wait();
}

/**
 * Finalizes the auction and distributes funds.
 * @param {*} auctionAddress address of the auction contract
 * @returns 
 */
async function finalizeAuction(auctionAddress) {
    const { auctionContract } = connectToAuction(auctionAddress);
    const tx = await auctionContract.finalize();
    return await tx.wait();
}

export { commitBid, revealBids, withdrawRefund, finalizeAuction };