import { connectToAuctionHost } from "./blockchain.js";

/**
 * Formulates the auction summary for display.
 * @param {*} summary - The raw auction summary from the contract.
 * @returns {Object} The formatted auction summary.
 */
function formulateAuctionSummary(summary) {
    return ({
        tokenID: summary.tokenId?.toString() ?? "0",
        domain: summary.domain,
        owner: summary.owner,
        auction: summary.auction, // address of the auction
        beneficiary: summary.beneficiary,
        phase: summary.phase !== undefined ? summary.phase?.toString() : null,
        finalized: Boolean(summary.finalized),
        commitEnd: summary.commitEnd?.toString() ?? "0",
        revealEnd: summary.revealEnd?.toString() ?? "0",
        winner: summary.winner,
        winningBid: summary.winningBid?.toString() ?? "0",
    });
}

/**
 * Fetches all auctions ever created.
 */
async function getAllAuctions() {
    const { auctionHost } = connectToAuctionHost();
    const summaries = await auctionHost.listAllAuctions();
    return summaries.map(formulateAuctionSummary);
}

/**
 * Fetches all ongoing auctions.
 */
async function getOngoingAuctions() {
    const { auctionHost } = connectToAuctionHost();
    const summaries = await auctionHost.listOngoingAuctions();
    return summaries.map(formulateAuctionSummary);
}

// expose API
export { getAllAuctions, getOngoingAuctions };