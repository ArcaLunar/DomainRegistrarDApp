#!/usr/bin/env bash
set -euo pipefail

PIDS=()

cleanup() {
    trap - INT TERM EXIT
    for pid in "${PIDS[@]}"; do
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    done
}

wait_for_rpc() {
    local url=$1
    for _ in {1..30}; do
        if curl -s -H "Content-Type: application/json" \
            --data '{"jsonrpc":"2.0","id":1,"method":"eth_chainId","params":[]}' \
            "$url" >/dev/null; then
            return 0
        fi
        sleep 1
    done
    echo "Failed to reach RPC at $url" >&2
    exit 1
}

trap cleanup INT TERM EXIT

anvil --block-time 12 &
PIDS+=($!)

wait_for_rpc "http://127.0.0.1:8545"

forge script script/Deploy.s.sol:InitializedAuctionHostScript \
    --rpc-url http://127.0.0.1:8545 \
    --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 \
    --broadcast

(cd backend && node server.js) &
PIDS+=($!)

(cd frontend && uv run python -m http.server 8000) &
PIDS+=($!)

wait "${PIDS[@]}"