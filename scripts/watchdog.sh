#!/usr/bin/env bash

# ierga Validator Toolkit
# Hardened Validator Health Watchdog
# License: MIT

set -euo pipefail
umask 077

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

SERVICE="${GENLAYER_NODE_SERVICE:-genlayer-node.service}"
MAX_BLOCKS="${GENLAYER_MAX_BLOCKS_BEHIND:-2}"

report() {
    local TIMESTAMP

    TIMESTAMP=$(date -Iseconds) || TIMESTAMP="unknown-time"

    printf '[%s] [%s] %s\n' \
        "$TIMESTAMP" "$1" "$2"
}

fail() {
    report ERROR "$*" >&2
    exit 3
}

for cmd in curl jq systemctl awk date; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 3
    fi
done

if [[ "$ENDPOINT" != "http://127.0.0.1:9153" ]]; then
    fail "Local operations endpoint required."
fi

if [[ ! "$SERVICE" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.@-]*\.service$ ||
      "${#SERVICE}" -gt 255 ]]; then
    fail "Invalid systemd service name."
fi

if [[ ! "$MAX_BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then
    fail "Invalid synchronization threshold."
fi

echo "=== ierga Hardened Validator Watchdog ==="
echo "Mode: report-only"
echo "Service: $SERVICE"
echo "Endpoint: $ENDPOINT"
echo "Maximum blocks behind: $MAX_BLOCKS"
echo

SERVICE_RESULT=0

systemctl is-active --quiet -- "$SERVICE" ||
    SERVICE_RESULT=$?

case "$SERVICE_RESULT" in
    0)
        report INFO "Node service is active."
        ;;
    3)
        report CRITICAL "Node service is not active."
        exit 2
        ;;
    4)
        fail "Node service not found."
        ;;
    *)
        fail "Unable to determine node service status."
        ;;
esac

if ! HEALTH=$(curl -q --noproxy '*' \
    -fsS --connect-timeout 5 --max-time 10 \
    "$ENDPOINT/health"); then

    report CRITICAL "Health endpoint unavailable."
    exit 2
fi

if ! jq -e -s '
    length == 1 and
    (.[0] |
        type == "object" and
        (.status | type == "string") and
        (.conditions | type == "object") and
        (.conditions | length > 0) and
        all(.conditions[];
            type == "object" and
            (.state | type == "string")
        )
    )
' <<< "$HEALTH" >/dev/null; then

    fail "Invalid health response."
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
    ' <<< "$HEALTH" ||
        fail "Unable to process degraded conditions."

    RESULT=1
else
    report INFO "All reported health conditions passed."
fi

EVENT_REASON=$(jq -r '
    .conditions["events.delivery"].reason // ""
' <<< "$HEALTH") ||
    fail "Unable to process event delivery status."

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

metrics_failure() {
    report ERROR "$*" >&2

    if (( RESULT == 2 )); then
        exit 2
    fi

    exit 3
}

if ! METRICS=$(curl -q --noproxy '*' \
    -fsS --connect-timeout 5 --max-time 10 \
    "$ENDPOINT/metrics"); then

    metrics_failure "Metrics endpoint unavailable."
fi

if [[ -z "${METRICS//[[:space:]]/}" ]]; then
    metrics_failure "Metrics response is empty."
fi

BLOCKS=$(awk '
    /^genlayer_node_blocks_behind[{ \t]/ {
        count++
        line=$0

        if (line ~ /^genlayer_node_blocks_behind\{/) {
            if (!sub(/^genlayer_node_blocks_behind\{.*\}[ \t]+/, "", line))
                invalid=1
        } else {
            sub(/^genlayer_node_blocks_behind[ \t]+/, "", line)
        }

        sub(/[ \t]+$/, "", line)

        fields=split(line, parts, /[ \t]+/)

        if (fields < 1 || fields > 2)
            invalid=1

        if (fields == 2 && parts[2] !~ /^-?[0-9]+$/)
            invalid=1

        value=parts[1]
    }

    END {
        if (count == 1 && !invalid)
            print value
    }
' <<< "$METRICS") ||
    metrics_failure "Unable to process synchronization metrics."

if [[ ! "$BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then
    metrics_failure "Synchronization metric missing or invalid."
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
