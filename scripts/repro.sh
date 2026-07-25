#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

RPC_URL="http://127.0.0.1:${ANVIL_PORT:-8545}"
PONDER_PORT="${PONDER_PORT:-42069}"
PONDER_RUNTIME="${PONDER_RUNTIME:-bun}"
PRIVATE_KEY="0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
LOG_DIR=".ponder/repro-logs"
ANVIL_LOG="$LOG_DIR/anvil.log"
PONDER_LOG="$LOG_DIR/ponder.log"
ANVIL_PID=""
PONDER_PID=""

cleanup() {
  [[ -n "$PONDER_PID" ]] && kill "$PONDER_PID" 2>/dev/null || true
  [[ -n "$ANVIL_PID" ]] && kill "$ANVIL_PID" 2>/dev/null || true
  [[ -n "$PONDER_PID" ]] && wait "$PONDER_PID" 2>/dev/null || true
  [[ -n "$ANVIL_PID" ]] && wait "$ANVIL_PID" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

for command in anvil cast forge jq "$PONDER_RUNTIME"; do
  command -v "$command" >/dev/null || {
    echo "Missing required command: $command" >&2
    exit 1
  }
done

case "$PONDER_RUNTIME" in
  bun) ponder_command=(bun --bun ponder) ;;
  node) ponder_command=(node node_modules/ponder/dist/esm/bin/ponder.js) ;;
  *)
    echo "PONDER_RUNTIME must be 'bun' or 'node'." >&2
    exit 1
    ;;
esac

rm -rf .ponder/pglite "$LOG_DIR"
mkdir -p "$LOG_DIR"

if cast block-number --rpc-url "$RPC_URL" >/dev/null 2>&1; then
  echo "An RPC server is already listening at $RPC_URL; choose ANVIL_PORT=<free port>." >&2
  exit 1
fi

echo "[runner] starting Anvil at $RPC_URL"
anvil --quiet --port "${ANVIL_PORT:-8545}" --chain-id 31337 >"$ANVIL_LOG" 2>&1 &
ANVIL_PID=$!

for _ in $(seq 1 100); do
  if cast block-number --rpc-url "$RPC_URL" >/dev/null 2>&1; then
    break
  fi
  if ! kill -0 "$ANVIL_PID" 2>/dev/null; then
    cat "$ANVIL_LOG" >&2
    exit 1
  fi
  sleep 0.05
done
cast block-number --rpc-url "$RPC_URL" >/dev/null

echo "[runner] deploying the event contract"
deployment="$(forge create contracts/CacheReferenceRepro.sol:CacheReferenceRepro \
  --broadcast \
  --json \
  --rpc-url "$RPC_URL" \
  --private-key "$PRIVATE_KEY")"
contract_address="$(jq -er '.deployedTo' <<<"$deployment")"
echo "[runner] deployed at $contract_address; starting ponder dev with PGlite using $PONDER_RUNTIME"

CONTRACT_ADDRESS="$contract_address" \
PONDER_RPC_URL="$RPC_URL" \
NO_COLOR=1 \
"${ponder_command[@]}" dev --disable-ui --port "$PONDER_PORT" >"$PONDER_LOG" 2>&1 &
PONDER_PID=$!

for _ in $(seq 1 300); do
  if grep -q "REPRO_PASS" "$PONDER_LOG"; then
    grep -E '\[repro\]|REPRO_PASS' "$PONDER_LOG"
    echo "[runner] success (Ponder log: $PONDER_LOG)"
    exit 0
  fi
  if grep -q "Build failed" "$PONDER_LOG" || ! kill -0 "$PONDER_PID" 2>/dev/null; then
    cat "$PONDER_LOG" >&2
    exit 1
  fi
  sleep 0.1
done

cat "$PONDER_LOG" >&2
echo "Timed out waiting for Ponder to reproduce the cache mutation." >&2
exit 1
