#!/usr/bin/env bash
# ierga Validator Toolkit
# Hardened Automatic Daily Snapshot Recovery Utility
# License: MIT

set -euo pipefail
umask 077

fail() {
    echo "Recovery error: $*" >&2
    exit 2
}

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" ||
    fail "Unable to locate toolkit scripts."

export GENLAYER_SNAPSHOT_DIR="${GENLAYER_SNAPSHOT_DIR:-$HOME/genlayer-node/clarke/data/node/snapshots}"

export GENLAYER_OPS_URL="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"

GENLAYER_OPS_URL="${GENLAYER_OPS_URL%/}"

VERIFY_SCRIPT="$SCRIPT_DIR/check-daily-snapshot.sh"
CREATE_SCRIPT="$SCRIPT_DIR/create-snapshot.sh"

for cmd in curl jq flock mkdir; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        fail "Missing dependency: $cmd"
    fi
done

if [[ "$GENLAYER_OPS_URL" != "http://127.0.0.1:9153" ]]; then
    fail "Only the local operations endpoint is permitted."
fi

for script in "$VERIFY_SCRIPT" "$CREATE_SCRIPT"; do
    if [[ ! -f "$script" || ! -r "$script" ]]; then
        fail "Required script unavailable: $script"
    fi
done

if [[ -L "$GENLAYER_SNAPSHOT_DIR" ]]; then
    fail "Symbolic link snapshot directory is not permitted."
fi

mkdir -p -- "$GENLAYER_SNAPSHOT_DIR" ||
    fail "Unable to create snapshot directory."

if [[ ! -d "$GENLAYER_SNAPSHOT_DIR" ||
      ! -r "$GENLAYER_SNAPSHOT_DIR" ||
      ! -w "$GENLAYER_SNAPSHOT_DIR" ||
      ! -x "$GENLAYER_SNAPSHOT_DIR" ]]; then
    fail "Snapshot directory is not accessible."
fi

LOCK_FILE="$GENLAYER_SNAPSHOT_DIR/.recovery.lock"

if [[ -L "$LOCK_FILE" ||
      ( -e "$LOCK_FILE" && ! -f "$LOCK_FILE" ) ]]; then
    fail "Unsafe recovery lock file."
fi

exec 9>>"$LOCK_FILE" ||
    fail "Unable to open recovery lock."

LOCK_RESULT=0

flock -n -E 3 9 || LOCK_RESULT=$?

case "$LOCK_RESULT" in
    0)
        ;;
    3)
        echo "Another recovery process is running." >&2
        exit 3
        ;;
    *)
        fail "Unable to acquire recovery lock."
        ;;
esac

echo "=== ierga Hardened Automatic Snapshot Recovery ==="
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
        fail "Snapshot verification failed with exit code $RESULT."
        ;;
esac

echo "Checking node health..."

if ! curl -q --noproxy '*' -fsS --max-time 10 \
    "$GENLAYER_OPS_URL/health" |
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
