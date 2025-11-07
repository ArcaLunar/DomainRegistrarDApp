import { API_BASE } from "./config.js";

/**
 * Resolves an address to its associated domains.
 * @param {string} address - The address to resolve.
 * @returns {Promise<string[]>} - A list of domains associated with the address.
 */
async function reverseResolveAddress(address) {
    const trimmed = address?.trim();
    if (!trimmed) throw new Error("Address is required");
    console.log("Resolving address:", address);

    const response = await fetch(`${API_BASE}/addresses/${encodeURIComponent(trimmed)}/domains`);
    if (!response.ok) {
        const message = await response.text();
        throw new Error(message || `Failed to resolve address: ${response.status}`);
    }

    const data = await response.json();
    console.log("Received domains:", data);
    return data.domains ?? [];
}


document.addEventListener("DOMContentLoaded", () => {
    const button = document.getElementById("address-query-button");
    const input = document.getElementById("address-input");
    const result = document.getElementById("address-domains-result");

    if (!button || !input || !result) {
        console.warn("Address query elements not found");
        return;
    }

    button.addEventListener("click", async () => {
        const address = input.value;
        result.textContent = "Loading...";

        try {
            const domains = await reverseResolveAddress(address);
            if (domains.length === 0) {
                result.textContent = "No domains found";
            } else {
                result.textContent = domains.join(", ");
            }
        } catch (error) {
            console.error(error);
            result.textContent = error.message ?? "Failed to resolve address";
        }
    });
});