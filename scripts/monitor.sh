#!/usr/bin/env bash
# ierga Validator Toolkit
# Hardened GenLayer Validator Health Monitor
# License: MIT

set -euo pipefail
umask 077

fail() {
    echo "Monitoring error: $*" >&2
    exit 2
}

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

for cmd in curl jq grep date free uptime df; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        fail "Missing dependency: $cmd"
    fi
done

if [[ "$ENDPOINT" != "http://127.0.0.1:9153" ]]; then
    fail "Only the local operations endpoint is permitted."
fi

echo "========================================"
echo "    ierga Hardened Validator Monitor"
echo "========================================"
echo "Date: $(date)"
echo "Endpoint: $ENDPOINT"

echo
echo "=== NODE HEALTH ==="

if ! HEALTH=$(curl -q --noproxy '*' \
    -fsS --connect-timeout 5 --max-time 10 \
    "$ENDPOINT/health"); then

    fail "Node health endpoint unavailable."
fi

if ! printf '%s\n' "$HEALTH" |
    jq -e -s '
        length == 1 and
        (.[0] |
            type == "object" and
            (.status | type == "string") and
            (.conditions |
                (type == "object" or type == "array") and
                length > 0
            ) and
            all(.conditions[];
                type == "object" and
                (.state | type == "string")
            )
        )
    ' >/dev/null; then

    fail "Invalid node health response."
fi

printf '%s\n' "$HEALTH" | jq .

HEALTH_RESULT=0

if ! printf '%s\n' "$HEALTH" |
    jq -e '
        .status == "healthy" and
        all(.conditions[]; .state == "healthy")
    ' >/dev/null; then

    HEALTH_RESULT=1

    echo "WARNING: Node health is degraded." >&2
fi

echo
echo "=== FETCHING LOCAL METRICS ==="

if ! METRICS=$(curl -q --noproxy '*' \
    -fsS --connect-timeout 5 --max-time 10 \
    "$ENDPOINT/metrics"); then

    fail "Metrics endpoint unavailable."
fi

if [[ -z "${METRICS//[[:space:]]/}" ]]; then
    fail "Metrics response is empty."
fi

show_metrics() {
    local RESULT=0

    printf '%s\n' "$METRICS" |
        grep -E "$1" || RESULT=$?

    case "$RESULT" in
        0)
            ;;
        1)
            echo "No matching metrics available."
            ;;
        *)
            fail "Unable to process metrics."
            ;;
    esac
}

echo
echo "=== CHAIN SYNCHRONIZATION ==="

show_metrics '^genlayer_node_.*blocks_behind'

echo
echo "=== CONSENSUS SUBMISSIONS ==="

show_metrics '^genlayer_node_consensus_submit_total\{'

echo
echo "=== GENVM EXECUTIONS ==="

show_metrics '^genlayer_node_genvm_executions_total\{'

echo
echo "=== GENVM EXECUTION TIME ==="

show_metrics '^genlayer_node_genvm_execution_time_seconds_total\{'

echo
echo "=== SYSTEM MEMORY ==="

free -h || fail "Unable to retrieve memory information."

echo
echo "=== CPU LOAD AND UPTIME ==="

uptime || fail "Unable to retrieve uptime information."

echo
echo "=== DISK USAGE ==="

df -h / || fail "Unable to retrieve disk information."

echo
echo "========================================"

if [[ "$HEALTH_RESULT" -eq 0 ]]; then
    echo "Monitoring completed: NODE HEALTHY."
else
    echo "Monitoring completed: NODE NOT HEALTHY."
fi

echo "========================================"

exit "$HEALTH_RESULT"
