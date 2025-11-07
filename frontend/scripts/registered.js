import { API_BASE } from './config.js';

async function fetchRegisteredDomains() {
    console.log(`Fetching from ${API_BASE}/domains`);
    const response = await fetch(`${API_BASE}/domains`);
    if (!response.ok) {
        throw new Error(`Failed to fetch domains: ${response.status}`);
    }
    return response.json();
}

function renderDomains(domains) {
    const container = document.getElementById("registered-domain-anchor");
    if (!container) return;

    container.innerHTML = "";

    domains.forEach(({ domain, owner }) => {
        const item = document.createElement("div");
        item.textContent = `${domain} — ${owner}`;
        container.appendChild(item);
    });
}

async function loadRegisteredDomains() {
    try {
        const domains = await fetchRegisteredDomains();
        renderDomains(domains);
    } catch (error) {
        console.error(error);
        const container = document.getElementById("registered-domain-anchor");
        if (container) {
            container.textContent = "Failed to load registered domains.";
        }
    }
}

document.addEventListener("DOMContentLoaded", loadRegisteredDomains);
