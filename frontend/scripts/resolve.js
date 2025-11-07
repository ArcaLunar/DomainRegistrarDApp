import { API_BASE } from "./config.js";

/**
 * Resolves a domain name to its owner.
 * @param {string} domain - The domain name to resolve.
 * @returns {Promise<string|null>} - The owner of the domain or null if not found.
 */
async function resolveDomain(domain) {
    const trimmed = domain?.trim();
    if (!trimmed) throw new Error("Domain is required");

    const response = await fetch(`${API_BASE}/domains/${encodeURIComponent(trimmed)}`);
    if (!response.ok) {
        const message = await response.text();
        throw new Error(message || `Failed to resolve domain: ${response.status}`);
    }

    const data = await response.json();
    return data.owner ?? null;
}

document.addEventListener("DOMContentLoaded", () => {
    const button = document.getElementById("domain-query-button");
    const input = document.getElementById("domain-input");
    const result = document.getElementById("domain-owner-result");

    if (!button || !input || !result) return;

    button.addEventListener("click", async () => {
        const domain = input.value;
        result.textContent = "Loading...";

        try {
            const owner = await resolveDomain(domain);
            result.textContent = owner || "No owner found";
        } catch (error) {
            console.error(error);
            result.textContent = error.message ?? "Failed to resolve domain";
        }
    });
});
