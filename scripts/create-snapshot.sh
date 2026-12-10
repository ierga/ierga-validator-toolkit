
#!/usr/bin/env bash

# ierga Validator Toolkit
# Secure GenVM Snapshot Utility
# License: MIT

set +x
set -euo pipefail
umask 077

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

SNAPSHOT_DIR="${GENLAYER_SNAPSHOT_DIR:-$HOME/genlayer-node/clarke/data/node/snapshots}"
TOKEN_FILE="${GENLAYER_SNAPSHOT_TOKEN_FILE:-$HOME/.config/genlayer/secrets/snapshot.token}"

for cmd in curl jq gzip tar sha256sum mktemp flock ln rm date mkdir; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 1
    fi
done

if [[ "$ENDPOINT" != "http://127.0.0.1:9153" ]]; then
    echo "Only the local operations endpoint is permitted." >&2
    exit 1
fi

if [[ ! -f "$TOKEN_FILE" || ! -r "$TOKEN_FILE" ]]; then
    echo "Snapshot token file unavailable." >&2
    exit 1
fi

mkdir -p -- "$SNAPSHOT_DIR"

exec 9>"$SNAPSHOT_DIR/.snapshot.lock"

if ! flock -n 9; then
    echo "Snapshot lock unavailable." >&2
    exit 1
fi

NAME="clarke-genvm-$(date +%Y%m%d-%H%M%S).tar.gz"
SNAPSHOT="$SNAPSHOT_DIR/$NAME"

if [[ -e "$SNAPSHOT" || -e "$SNAPSHOT.sha256" ]]; then
    echo "Snapshot filename already exists." >&2
    exit 1
fi

TEMP_FILE=""
TEMP_CHECKSUM=""
PUBLISHED_ARCHIVE=0
PUBLISHED_CHECKSUM=0
SUCCESS=0

cleanup() {
    unset TOKEN

    [[ -z "$TEMP_FILE" ]] || rm -f -- "$TEMP_FILE"
    [[ -z "$TEMP_CHECKSUM" ]] || rm -f -- "$TEMP_CHECKSUM"

    if (( SUCCESS == 0 )); then
        if (( PUBLISHED_CHECKSUM == 1 )); then
            rm -f -- "$SNAPSHOT.sha256"
        fi

        if (( PUBLISHED_ARCHIVE == 1 )); then
            rm -f -- "$SNAPSHOT"
        fi
    fi
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

TOKEN=$(<"$TOKEN_FILE")

if [[ ! "$TOKEN" =~ ^[a-fA-F0-9]{64}$ ]]; then
    echo "Invalid snapshot token format." >&2
    exit 1
fi

TEMP_FILE=$(mktemp "$SNAPSHOT_DIR/.snapshot.XXXXXX.partial")
TEMP_CHECKSUM=$(mktemp "$SNAPSHOT_DIR/.checksum.XXXXXX.partial")

echo "=== ierga Secure GenVM Snapshot Utility ==="
echo "Creating snapshot..."

if ! printf 'header = "Authorization: Bearer %s"\n' "$TOKEN" |
    curl -q \
        --config - \
        --noproxy '*' \
        --fail \
        --silent \
        --show-error \
        --connect-timeout 10 \
        --max-time 1800 \
        -X POST "$ENDPOINT/snapshot" \
        -H 'Content-Type: application/json' \
        -d '{"scope":"genvm"}' \
        -o "$TEMP_FILE"
then
    echo "Snapshot request failed." >&2
    exit 1
fi

unset TOKEN

echo "Checking archive integrity..."

gzip -t "$TEMP_FILE"

tar -tzf "$TEMP_FILE" >/dev/null

tar -xOzf "$TEMP_FILE" snapshot.json |
    jq -e '.version == 1 and .scopes == ["genvm"]' >/dev/null

echo "Generating SHA-256 checksum..."

HASH_LINE=$(sha256sum < "$TEMP_FILE")
HASH="${HASH_LINE%% *}"

printf '%s  %s\n' "$HASH" "$NAME" > "$TEMP_CHECKSUM"

ln -T -- "$TEMP_FILE" "$SNAPSHOT"
PUBLISHED_ARCHIVE=1

ln -T -- "$TEMP_CHECKSUM" "$SNAPSHOT.sha256"
PUBLISHED_CHECKSUM=1

(
    cd "$SNAPSHOT_DIR"
    sha256sum -c -- "$NAME.sha256"
)

SUCCESS=1

echo
echo "Snapshot successfully created and verified."
echo "Archive: $SNAPSHOT"
echo "Checksum: $SNAPSHOT.sha256"

exit 0
