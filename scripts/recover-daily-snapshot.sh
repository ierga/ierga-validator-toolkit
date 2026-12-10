#!/usr/bin/env bash
# ierga Validator Toolkit
# Automatic Daily Snapshot Recovery Utility
# License: MIT

set -euo pipefail
umask 077

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

export GENLAYER_SNAPSHOT_DIR="${GENLAYER_SNAPSHOT_DIR:-$HOME/genlayer-node/clarke/data/node/snapshots}"

export GENLAYER_OPS_URL="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"

VERIFY_SCRIPT="$SCRIPT_DIR/check-daily-snapshot.sh"
CREATE_SCRIPT="$SCRIPT_DIR/create-snapshot.sh"

for cmd in curl jq flock; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 2
    fi
done

for script in "$VERIFY_SCRIPT" "$CREATE_SCRIPT"; do
    if [[ ! -r "$script" ]]; then
        echo "Required script unavailable: $script" >&2
        exit 2
    fi
done

mkdir -p "$GENLAYER_SNAPSHOT_DIR"

exec 9>"$GENLAYER_SNAPSHOT_DIR/.recovery.lock"

if ! flock -n 9; then
    echo "Another recovery process is running." >&2
    exit 3
fi

echo "=== ierga Automatic Snapshot Recovery ==="
echo "Checking today's snapshot..."

RESULT=0

bash "$VERIFY_SCRIPT" || RESULT=$?

case "$RESULT" in
    0)
        echo "Recovery not required."
        exit 0
        ;;
    1)
        echo "Valid daily snapshot unavailable."
        ;;
    *)
        echo "Verification error: $RESULT" >&2
        echo "Recovery aborted." >&2
        exit 2
        ;;
esac

echo "Checking node readiness..."

if [[ "${GENLAYER_OPS_URL%/}" != "http://127.0.0.1:9153" ]]; then
    echo "Recovery requires the local operations endpoint." >&2
    exit 2
fi

if ! curl -q -fsS --max-time 10 \
    "${GENLAYER_OPS_URL%/}/health" |
    jq -e '
        .status == "healthy" and
        (.conditions | length > 0) and
        all(.conditions[]; .state == "healthy")
    ' >/dev/null
then
    echo "Node is not ready. Recovery aborted." >&2
    exit 4
fi

echo "Node health check passed."
echo "Starting snapshot recovery..."

if ! bash "$CREATE_SCRIPT"; then
    echo "Snapshot creation failed." >&2
    exit 5
fi

echo "Verifying recovered snapshot..."

if ! bash "$VERIFY_SCRIPT"; then
    echo "Post-recovery verification failed." >&2
    exit 6
fi

echo "Automatic snapshot recovery completed successfully."

exit 0
