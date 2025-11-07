import { connectToAuctionHost } from './connect.js';

/**
 * Fetches the registered domain names.
 * @returns {Object[]} An array of objects containing domain names and their owners.
 */
async function getRegisteredDomains(runner = null) {
    const { auctionHost } = await connectToAuctionHost(runner);
    const [domains, owners] = await auctionHost.listRegisteredDomains();

    return domains.map((domain, index) => ({
        domain,
        owner: owners[index],
    }));
}

/**
 * Resolves a domain name to its owner's address.
 * @param {*} domain - The domain name to resolve.
 * @returns {String} The owner's address associated with the domain name.
 */
async function resolveDomain(domain, runner = null) {
    const { auctionHost } = await connectToAuctionHost(runner);
    const owner = await auctionHost.resolve(domain);
    return owner;
}

/**
 * Resolves a user address to a list of domain names.
 * @param {*} address - The user address to resolve.
 * @returns {String[]} The list of domain names associated with the user.
 */
async function reverseResolveAddress(address, runner = null) {
    const { auctionHost } = await connectToAuctionHost(runner);
    const domains = await auctionHost.reverseResolve(address);
    return domains;
}

// console.log(await getRegisteredDomains());
// console.log(await resolveDomain("example1.ntu"));
// console.log(await reverseResolveAddress("0xCf7Ed3AccA5a467e9e704C703E8D87F634fB0Fc9"));

// Export functions
export { getRegisteredDomains, resolveDomain, reverseResolveAddress };