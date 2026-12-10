#!/usr/bin/env bash
# ierga Validator Toolkit
# Automated GenVM Snapshot Utility
# License: MIT

set -euo pipefail
umask 077

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

SNAPSHOT_DIR="${GENLAYER_SNAPSHOT_DIR:-$HOME/genlayer-node/clarke/data/node/snapshots}"

TOKEN_FILE="${GENLAYER_SNAPSHOT_TOKEN_FILE:-$HOME/.config/genlayer/secrets/snapshot.token}"

for cmd in curl jq gzip tar sha256sum mktemp flock; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 1
    fi
done

if [[ ! -r "$TOKEN_FILE" ]]; then
    echo "ERROR: Snapshot token file unavailable." >&2
    exit 1
fi

mkdir -p "$SNAPSHOT_DIR"

exec 9>"$SNAPSHOT_DIR/.snapshot.lock"

if ! flock -n 9; then
    echo "Another toolkit snapshot is already running." >&2
    exit 1
fi

SNAPSHOT="$SNAPSHOT_DIR/clarke-genvm-$(date +%Y%m%d-%H%M%S).tar.gz"

if [[ -e "$SNAPSHOT" ]]; then
    echo "ERROR: Snapshot filename already exists." >&2
    exit 1
fi

TEMP_FILE=$(mktemp "$SNAPSHOT_DIR/.snapshot.XXXXXX.partial")

trap 'rm -f -- "$TEMP_FILE"' EXIT

TOKEN=$(<"$TOKEN_FILE")

if [[ ! "$TOKEN" =~ ^[a-fA-F0-9]{64}$ ]]; then
    echo "ERROR: Expected a 64-character hexadecimal token." >&2
    exit 1
fi

echo "=== ierga GenVM Snapshot Utility ==="
echo "Creating snapshot..."

printf 'header = "Authorization: Bearer %s"\n' "$TOKEN" |
    curl --config - \
        --fail \
        --silent \
        --show-error \
        --connect-timeout 10 \
        --max-time 1800 \
        -X POST "$ENDPOINT/snapshot" \
        -H 'Content-Type: application/json' \
        -d '{"scope":"genvm"}' \
        -o "$TEMP_FILE"

unset TOKEN

echo "Checking archive integrity..."

gzip -t "$TEMP_FILE"
tar -tzf "$TEMP_FILE" >/dev/null

tar -xOzf "$TEMP_FILE" snapshot.json |
    jq -e '.version == 1 and .scopes == ["genvm"]' >/dev/null

mv -- "$TEMP_FILE" "$SNAPSHOT"

echo "Generating SHA-256 checksum..."

(
    cd "$SNAPSHOT_DIR"
    FILE_NAME=$(basename "$SNAPSHOT")
    sha256sum "$FILE_NAME" > "$FILE_NAME.sha256"
    sha256sum -c "$FILE_NAME.sha256"
)

echo
echo "Snapshot successfully created and verified."
ls -lh "$SNAPSHOT" "$SNAPSHOT.sha256"
