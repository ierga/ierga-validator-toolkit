#!/usr/bin/env bash

# ierga Validator Toolkit
# Node Readiness and Startup Protection Utility
# License: MIT

set -euo pipefail

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"
SERVICE="${GENLAYER_NODE_SERVICE:-genlayer-node.service}"
MAX_ATTEMPTS="${GENLAYER_READY_ATTEMPTS:-60}"
INTERVAL="${GENLAYER_READY_INTERVAL:-10}"
MAX_BLOCKS="${GENLAYER_MAX_BLOCKS_BEHIND:-2}"

for cmd in curl jq systemctl awk sleep; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 2
    fi
done

if [[ ! "$MAX_ATTEMPTS" =~ ^[1-9][0-9]{0,3}$ ]] ||
   [[ ! "$INTERVAL" =~ ^[1-9][0-9]{0,3}$ ]] ||
   [[ ! "$MAX_BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then
    echo "Invalid readiness configuration." >&2
    exit 2
fi

if [[ "$ENDPOINT" != "http://127.0.0.1:9153" ]]; then
    echo "Local operations endpoint required." >&2
    exit 2
fi

echo "=== ierga Node Readiness Utility ==="
echo "Service: $SERVICE"
echo "Endpoint: $ENDPOINT"
echo "Maximum attempts: $MAX_ATTEMPTS"
echo "Retry interval: ${INTERVAL}s"
echo "Maximum blocks behind: $MAX_BLOCKS"
echo

for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do

    echo "Readiness check $attempt/$MAX_ATTEMPTS"

    if ! systemctl is-active --quiet "$SERVICE"; then

        echo "Node service is not active."

    elif ! HEALTH=$(curl -q --noproxy '*' -fsS \
        --max-time 5 "$ENDPOINT/health"); then

        echo "Operations endpoint unavailable."

    elif ! jq -e '
        .status == "healthy" and
        (.conditions | length > 0) and
        all(.conditions[]; .state == "healthy")
    ' <<< "$HEALTH" >/dev/null; then

        echo "Node health conditions not satisfied."

    elif ! METRICS=$(curl -q --noproxy '*' -fsS \
        --max-time 5 "$ENDPOINT/metrics"); then

        echo "Node metrics unavailable."

    else

        BLOCKS=$(awk '
            /^genlayer_node_blocks_behind[{ ]/ {
                count++
                value=$NF
            }
            END {
                if (count == 1) print value
            }
        ' <<< "$METRICS")

        if [[ "$BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]] &&
           (( BLOCKS <= MAX_BLOCKS )); then

            echo
            echo "Node service is active."
            echo "All health conditions passed."
            echo "Blocks behind: $BLOCKS"
            echo "Node is ready."
            exit 0

        fi

        echo "Chain synchronization not confirmed."
        echo "Blocks behind: ${BLOCKS:-unknown}"

    fi

    if (( attempt < MAX_ATTEMPTS )); then
        echo "Retrying in ${INTERVAL}s..."
        sleep "$INTERVAL"
    fi

done

echo "Node readiness timeout." >&2
exit 1
