#!/usr/bin/env bash
# ierga Validator Toolkit
# GenLayer Validator Health Monitor
# License: MIT

set -euo pipefail

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

for cmd in curl jq; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 1
    fi
done

echo "========================================"
echo "       ierga Validator Monitor"
echo "========================================"
echo "Date: $(date)"
echo "Endpoint: $ENDPOINT"

echo
echo "=== NODE HEALTH ==="

if ! HEALTH=$(curl -fsS --max-time 10 "$ENDPOINT/health"); then
    echo "ERROR: Node health endpoint unavailable." >&2
    exit 1
fi

printf '%s\n' "$HEALTH" | jq .

echo
echo "=== FETCHING LOCAL METRICS ==="

if ! METRICS=$(curl -fsS --max-time 10 "$ENDPOINT/metrics"); then
    echo "ERROR: Metrics endpoint unavailable." >&2
    exit 1
fi

show_metrics() {
    printf '%s\n' "$METRICS" | grep -E "$1" ||
        echo "No matching metrics available."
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
free -h

echo
echo "=== CPU LOAD AND UPTIME ==="
uptime

echo
echo "=== DISK USAGE ==="
df -h /

echo
echo "========================================"
echo "Monitoring check completed."
echo "========================================"
