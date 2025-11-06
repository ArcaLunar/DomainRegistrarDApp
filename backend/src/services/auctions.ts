import { connectToAuctionHost } from "./connect.ts";

/**
 * JavaScript class Interface for AuctionSummary as in Solidity.
 */
class AuctionSummary {
    tokenID: string;
    domain: string;
    owner: string;
    auction_address: string;
    beneficiary: string;
    phase: Number | null;
    finalized: boolean;
    commitEnd: string;
    revealEnd: string;
    winner: string;
    winningBid: string;

    constructor(tokenID: any, domain: any, owner: any, auction: any, beneficiary: any, phase: any, finalized: any, commitEnd: any, revealEnd: any, winner: any, winningBid: any) {
        this.tokenID = tokenID?.toString() ?? "0";
        this.domain = domain?.toString() ?? "";
        this.owner = owner?.toString() ?? "";
        this.auction_address = auction?.toString() ?? "";
        this.beneficiary = beneficiary?.toString() ?? "";
        this.phase = phase !== undefined ? phase?.toString() : null;
        this.finalized = Boolean(finalized);
        this.commitEnd = commitEnd?.toString() ?? "0";
        this.revealEnd = revealEnd?.toString() ?? "0";
        this.winner = winner?.toString() ?? "";
        this.winningBid = winningBid?.toString() ?? "0";
    }

    /**
     * Formulates the auction summary for display.
     * @param {*} summary - The raw auction summary from the contract.
     * @returns {Object} The formatted auction summary.
     */
    static fromObject(summary: any): AuctionSummary {
        return new AuctionSummary(
            summary.tokenId,
            summary.domain,
            summary.owner,
            summary.auction,
            summary.beneficiary,
            summary.phase,
            summary.finalized,
            summary.commitEnd,
            summary.revealEnd,
            summary.winner,
            summary.winningBid
        );
    }
}

/**
 * Fetches all auctions ever created.
 */
async function getAllAuctions() {
    const { auctionHost } = connectToAuctionHost();
    const summaries = await auctionHost.listAllAuctions();
    return summaries.map(AuctionSummary.fromObject);
}

/**
 * Fetches all ongoing auctions.
 */
async function getOngoingAuctions() {
    const { auctionHost } = connectToAuctionHost();
    const summaries = await auctionHost.listOngoingAuctions();
    return summaries.map(AuctionSummary.fromObject);
}

// expose API
export { getAllAuctions, getOngoingAuctions, AuctionSummary };