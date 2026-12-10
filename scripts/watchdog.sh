#!/usr/bin/env bash

# ierga Validator Toolkit
# Validator Health Watchdog
# License: MIT

set -euo pipefail

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

SERVICE="${GENLAYER_NODE_SERVICE:-genlayer-node.service}"
MAX_BLOCKS="${GENLAYER_MAX_BLOCKS_BEHIND:-2}"

report() {
    printf '[%s] [%s] %s\n' \
        "$(date -Iseconds)" "$1" "$2"
}

for cmd in curl jq systemctl awk date; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 3
    fi
done

if [[ "$ENDPOINT" != "http://127.0.0.1:9153" ]]; then
    report ERROR "Local operations endpoint required."
    exit 3
fi

if [[ ! "$MAX_BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then
    report ERROR "Invalid synchronization threshold."
    exit 3
fi

echo "=== ierga Validator Watchdog ==="
echo "Mode: report-only"
echo "Service: $SERVICE"
echo "Endpoint: $ENDPOINT"
echo "Maximum blocks behind: $MAX_BLOCKS"
echo

if ! systemctl is-active --quiet "$SERVICE"; then
    report CRITICAL "Node service is not active."
    exit 2
fi

report INFO "Node service is active."

if ! HEALTH=$(curl -q --noproxy '*' -fsS \
    --max-time 10 "$ENDPOINT/health"); then

    report CRITICAL "Health endpoint unavailable."
    exit 2
fi

if ! jq -e '
    type == "object" and
    (.status | type == "string") and
    (.conditions | type == "object") and
    (.conditions | length > 0) and
    all(.conditions[]; (.state | type == "string"))
' <<< "$HEALTH" >/dev/null; then

    report ERROR "Invalid health response."
    exit 3
fi

RESULT=0

if ! jq -e '
    .status == "healthy" and
    all(.conditions[]; .state == "healthy")
' <<< "$HEALTH" >/dev/null; then

    report WARNING "Node health is degraded."

    jq -c '
        .conditions | to_entries[] |
        select(.value.state != "healthy") |
        {
            condition: .key,
            state: .value.state,
            reason: .value.reason,
            consecutive_failures: .value.consecutive_failures
        }
    ' <<< "$HEALTH"

    RESULT=1
else
    report INFO "All reported health conditions passed."
fi

EVENT_REASON=$(jq -r '
    .conditions["events.delivery"].reason // ""
' <<< "$HEALTH")

case "$EVENT_REASON" in
    events_delivery_lagging)
        report WARNING "Event delivery lagging. Monitor progress."
        RESULT=1
        ;;
    events_delivery_stalled)
        report CRITICAL "Event delivery stalled. Investigate chain RPC."
        RESULT=2
        ;;
    events_router_stuck)
        report CRITICAL "Event router stuck. Investigate node logs."
        RESULT=2
        ;;
esac

if ! METRICS=$(curl -q --noproxy '*' -fsS \
    --max-time 10 "$ENDPOINT/metrics"); then

    report ERROR "Metrics endpoint unavailable."

    if (( RESULT == 2 )); then
        exit 2
    fi

    exit 3
fi

BLOCKS=$(awk '
    /^genlayer_node_blocks_behind[{ ]/ {
        count++
        value=$NF
    }
    END {
        if (count == 1) print value
    }
' <<< "$METRICS")

if [[ ! "$BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then
    report ERROR "Synchronization metric missing or invalid."

    if (( RESULT == 2 )); then
        exit 2
    fi

    exit 3
fi

if (( BLOCKS > MAX_BLOCKS )); then
    report WARNING "Chain synchronization lag: $BLOCKS blocks."

    if (( RESULT == 0 )); then
        RESULT=1
    fi
else
    report INFO "Chain synchronization acceptable: $BLOCKS blocks."
fi

echo

case "$RESULT" in
    0)
        report INFO "Watchdog check passed."
        ;;
    1)
        report WARNING "Operational degradation detected."
        ;;
    2)
        report CRITICAL "Manual investigation required."
        ;;
esac

echo "No automatic restart performed."

exit "$RESULT"
