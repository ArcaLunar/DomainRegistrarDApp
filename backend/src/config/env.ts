import { existsSync } from "fs";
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
function loadEnv(env_path: string | undefined) {
    const resolvedPath = env_path ? path.resolve(env_path) : path.join(process.cwd(), ".env");

    if (existsSync(resolvedPath)) dotenv.config({ path: resolvedPath });
    else dotenv.config();

    return {
        ...DEFAULTS,
        ...process.env,
    };
}

export { loadEnv };