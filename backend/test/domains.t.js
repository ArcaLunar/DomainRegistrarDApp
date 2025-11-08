import { getRegisteredDomains, resolveDomain, reverseResolveAddress } from "../src/services/domains.js";

console.log(await getRegisteredDomains());
console.log(`Owner is ${await resolveDomain("example2.ntu")}`);
console.log(`Addresses are ${await reverseResolveAddress("0xCf7Ed3AccA5a467e9e704C703E8D87F634fB0Fc9")}`);
