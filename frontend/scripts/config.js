const API_BASE = "http://localhost:4001/api";

/**
 * Retrieve JSON response from the given API subpath
 * @param {*} subpath 
 * @returns JSON response from the API
 */
async function getResponse(subpath) {
    const response = await fetch(`${API_BASE}/${subpath}`);
    if (!response.ok) {
        throw new Error(`HTTP error! status: ${response.status}`);
    }
    return response.json();
}

export { API_BASE };