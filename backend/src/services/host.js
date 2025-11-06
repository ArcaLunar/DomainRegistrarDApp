import { connectToAuctionHost, env } from "./connect.js";
import { AuctionSummary } from "./summary.js";

function toBigNumberish(value, label) {
    if (typeof value === "bigint") return value;
    if (typeof value === "number") return BigInt(value);
    if (typeof value === "string" && value.length > 0) return BigInt(value);
    throw new Error(`Invalid ${label} value`);
}

async function declareDomain(domain) {
    if (!domain) throw new Error("Domain is required");

    const { auctionHost } = connectToAuctionHost(env.PRIVATE_KEY); // only admin
    const tokenID = await auctionHost.declareDomain.staticCall(domain);
    const tx = await auctionHost.declareDomain(domain);
    const receipt = await tx.wait();

    return { tokenID: tokenID.toString(), receipt };
}

async function declareDomainFor(owner, domain) {
    if (!owner) throw new Error("Owner address is required");
    if (!domain) throw new Error("Domain is required");

    const { auctionHost } = connectToAuctionHost(env.PRIVATE_KEY);
    const tokenID = await auctionHost.declareDomainFor.staticCall(owner, domain);
    const tx = await auctionHost.declareDomainFor(owner, domain);
    const receipt = await tx.wait();

    return { tokenID: tokenID.toString(), receipt };
}

async function createAuctionFor(beneficiary, domain, commitDuration, revealDuration, privateKey) {
    if (!beneficiary) throw new Error("Beneficiary address is required");
    if (!domain) throw new Error("Domain is required");
    if (!privateKey) throw new Error("Private key is required");

    const commit = toBigNumberish(commitDuration, "commitDuration");
    const reveal = toBigNumberish(revealDuration, "revealDuration");

    const { auctionHost } = connectToAuctionHost(privateKey);
    const [tokenID, auctionAddress] = await auctionHost.createAuctionFor.staticCall(
        beneficiary,
        domain,
        commit,
        reveal
    );
    const tx = await auctionHost.createAuctionFor(beneficiary, domain, commit, reveal);
    const receipt = await tx.wait();

    return { tokenID: tokenID.toString(), auctionAddress, receipt };
}

async function finalizeAuction(tokenID) {
    if (tokenID === undefined || tokenID === null) throw new Error("tokenID is required");

    const token = toBigNumberish(tokenID, "tokenID");
    const { auctionHost } = connectToAuctionHost();

    const finalizeFn = auctionHost["finalizeAuction(uint256)"];
    const expectedSummary = await finalizeFn.staticCall(token);
    const tx = await finalizeFn(token);
    const receipt = await tx.wait();

    return { summary: AuctionSummary.fromObject(expectedSummary), receipt };
}

export { declareDomain, declareDomainFor, createAuctionFor, finalizeAuction };
