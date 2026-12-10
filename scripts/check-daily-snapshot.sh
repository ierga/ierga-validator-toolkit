#!/usr/bin/env bash
# ierga Validator Toolkit
# Daily GenVM Snapshot Verification Utility
# License: MIT

set -euo pipefail

SNAPSHOT_DIR="${GENLAYER_SNAPSHOT_DIR:-$HOME/genlayer-node/clarke/data/node/snapshots}"

TODAY=$(date +%Y%m%d)

for cmd in sha256sum gzip tar jq; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 2
    fi
done

echo "=== ierga Daily Snapshot Verification ==="
echo "Date: $TODAY"
echo "Directory: $SNAPSHOT_DIR"

if [[ ! -d "$SNAPSHOT_DIR" ]]; then
    echo "Snapshot directory does not exist."
    echo "Snapshot creation required."
    exit 1
fi

shopt -s nullglob

for SNAPSHOT in "$SNAPSHOT_DIR"/clarke-genvm-"$TODAY"-*.tar.gz; do

    FILE_NAME=$(basename "$SNAPSHOT")

    echo "Checking: $FILE_NAME"

    if [[ ! -s "$SNAPSHOT" ]]; then
        echo "Invalid or empty archive."
        continue
    fi

    if [[ ! -s "$SNAPSHOT.sha256" ]]; then
        echo "Checksum file missing."
        continue
    fi

    if (
        cd "$SNAPSHOT_DIR"
        EXPECTED=$(sha256sum "$FILE_NAME")
        [[ "$EXPECTED" == "$(cat "$FILE_NAME.sha256")" ]]
    ) &&
        gzip -t "$SNAPSHOT" &&
        tar -tzf "$SNAPSHOT" >/dev/null &&
        tar -xOzf "$SNAPSHOT" snapshot.json |
        jq -e '.version == 1 and .scopes == ["genvm"]' >/dev/null
    then
        echo "Today's snapshot exists and is valid."
        echo "Verified archive: $FILE_NAME"
        echo "No recovery required."
        exit 0
    fi

    echo "Snapshot integrity verification failed."

done

echo "No valid snapshot found for today."
echo "Snapshot creation required."

exit 1
