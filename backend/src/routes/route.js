import { Router } from "express";
import { getAllAuctions, getOngoingAuctions } from "../services/summary.js";
import { getRegisteredDomains, resolveDomain, reverseResolveAddress } from "../services/domains.js";
import { declareDomain, declareDomainFor, createAuctionFor, finalizeAuction as finalizeHostAuction } from "../services/host.js";
import { commitBid, revealBids, withdrawRefund, finalizeAuction as finalizeBlindAuction } from "../services/bid.js";
import { getAuctionABI, getAuctionHostABI } from "../services/abi.js";

const router = Router();

const asyncHandler = (fn) => (req, res, next) => {
	Promise.resolve(fn(req, res, next)).catch(next);
};

router.get(
	"/abi/auction",
	asyncHandler(async (_req, res) => {
		console.log("Requested Auction ABI");
		const abi = await getAuctionABI();
		res.json(abi);
	})
);

router.get(
	"/abi/host",
	asyncHandler(async (_req, res) => {
		console.log("Requested Auction Host ABI");
		const abi = await getAuctionHostABI();
		res.json(abi);
	})
);

// router.get(
// 	"/auctions",
// 	asyncHandler(async (_req, res) => {
// 		const auctions = await getAllAuctions();
// 		res.json(auctions);
// 	})
// );

// router.get(
// 	"/auctions/ongoing",
// 	asyncHandler(async (_req, res) => {
// 		const auctions = await getOngoingAuctions();
// 		res.json(auctions);
// 	})
// );

// router.post(
// 	"/auctions/:auctionAddress/bids",
// 	asyncHandler(async (req, res) => {
// 		const { auctionAddress } = req.params;
// 		const { amount, fake = false, secret } = req.body;
// 		if (amount === undefined || secret === undefined) {
// 			return res.status(400).json({ error: "amount and secret are required" });
// 		}

// 		const receipt = await commitBid(auctionAddress, amount, fake, secret);
// 		res.status(201).json({ receipt });
// 	})
// );

// router.post(
// 	"/auctions/:auctionAddress/reveals",
// 	asyncHandler(async (req, res) => {
// 		const { auctionAddress } = req.params;
// 		const { bids } = req.body;
// 		if (!Array.isArray(bids) || bids.length === 0) {
// 			return res.status(400).json({ error: "bids array is required" });
// 		}

// 		const receipt = await revealBids(auctionAddress, bids);
// 		res.json({ receipt });
// 	})
// );

// router.post(
// 	"/auctions/:auctionAddress/withdraw",
// 	asyncHandler(async (req, res) => {
// 		const { auctionAddress } = req.params;
// 		const receipt = await withdrawRefund(auctionAddress);
// 		res.json({ receipt });
// 	})
// );

// router.post(
// 	"/auctions/:auctionAddress/finalize",
// 	asyncHandler(async (req, res) => {
// 		const { auctionAddress } = req.params;
// 		const receipt = await finalizeBlindAuction(auctionAddress);
// 		res.json({ receipt });
// 	})
// );

// router.get(
// 	"/domains",
// 	asyncHandler(async (_req, res) => {
// 		const domains = await getRegisteredDomains();
// 		res.json(domains);
// 	})
// );

// router.get(
// 	"/domains/:domain",
// 	asyncHandler(async (req, res) => {
// 		const { domain } = req.params;
// 		const owner = await resolveDomain(domain);
// 		res.json({ domain, owner });
// 	})
// );

// router.get(
// 	"/addresses/:address/domains",
// 	asyncHandler(async (req, res) => {
// 		const { address } = req.params;
// 		const domains = await reverseResolveAddress(address);
// 		res.json({ address, domains });
// 	})
// );

// router.post(
// 	"/host/domains",
// 	asyncHandler(async (req, res) => {
// 		const { domain } = req.body;
// 		if (!domain) return res.status(400).json({ error: "domain is required" });

// 		const result = await declareDomain(domain);
// 		res.status(201).json(result);
// 	})
// );

// router.post(
// 	"/host/domains/assign",
// 	asyncHandler(async (req, res) => {
// 		const { owner, domain } = req.body;
// 		if (!owner || !domain) return res.status(400).json({ error: "owner and domain are required" });

// 		const result = await declareDomainFor(owner, domain);
// 		res.status(201).json(result);
// 	})
// );

// router.post(
// 	"/host/auctions",
// 	asyncHandler(async (req, res) => {
// 		const { beneficiary, domain, commitDuration, revealDuration } = req.body;
// 		if (!beneficiary || !domain) {
// 			return res.status(400).json({ error: "beneficiary and domain are required" });
// 		}

// 		const result = await createAuctionFor(beneficiary, domain, commitDuration, revealDuration);
// 		res.status(201).json(result);
// 	})
// );

// router.post(
// 	"/host/auctions/:tokenId/finalize",
// 	asyncHandler(async (req, res) => {
// 		const { tokenId } = req.params;
// 		const result = await finalizeHostAuction(tokenId);
// 		res.json(result);
// 	})
// );

export default router;
