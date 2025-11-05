import * as fs from "fs-extra";
import path from "path";
import dotenv from "dotenv";

const DEFAULTS = {
    PORT: "4001",
    RPC_URL: "http://localhost:8545",
    CONTRACT_ADDRESS: "",
    ALLOW_ORIGINS: "*",
};

/**
 * Load environment variables from a .env file
 * @param {String} env_path 
 */
function loadEnv(env_path) {
    const resolvedPath = env_path || path.join(process.cwd(), ".env");

    if (fs.existsSync(resolvedPath)) dotenv.config({ path: resolvedPath });
    else dotenv.config();
}

export { loadEnv };