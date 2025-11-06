import express from "express";
import cors from "cors";
import path from "path";
import { fileURLToPath } from "url";
import { loadEnv } from "./src/config/env.js";
import apiRouter from "./src/routes/route.js";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

const app = express();
const env = loadEnv(path.join(__dirname, ".env"));

app.use(cors({ origin: env.ALLOW_ORIGINS, credentials: true }));
app.use(express.json());

app.get("/health", (_req, res) => {
    res.json({ status: "OK", chain: env.RPC_URL ?? "unknown" });
});

app.use("/api", apiRouter);

app.use((err, _req, res, _next) => {
    console.error(err);
    const status = err.status || 500;
    res.status(status).json({ error: err.message ?? "Internal Server Error" });
});

const PORT = env.PORT || 4001;
app.listen(PORT, () => {
    console.log(`Server is running on port ${PORT}`);
});