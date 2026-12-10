#!/usr/bin/env bash
# ierga Validator Toolkit
# Hardened Daily GenVM Snapshot Verification Utility
# License: MIT

set -euo pipefail
umask 077

SNAPSHOT_DIR="${GENLAYER_SNAPSHOT_DIR:-$HOME/genlayer-node/clarke/data/node/snapshots}"

fail() {
    echo "Verification error: $*" >&2
    exit 2
}

for cmd in sha256sum gzip tar jq date cat; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        fail "Missing dependency: $cmd"
    fi
done

TODAY=$(date +%Y%m%d) || fail "Unable to determine current date."

echo "=== ierga Hardened Daily Snapshot Verification ==="
echo "Date: $TODAY"
echo "Directory: $SNAPSHOT_DIR"

if [[ -L "$SNAPSHOT_DIR" ]]; then
    fail "Symbolic link snapshot directory is not permitted."
fi

if [[ ! -e "$SNAPSHOT_DIR" ]]; then

    PARENT="$SNAPSHOT_DIR"

    while [[ ! -e "$PARENT" && ! -L "$PARENT" ]]; do
        NEXT="${PARENT%/*}"

        if [[ "$NEXT" == "$PARENT" ]]; then
            NEXT="."
        elif [[ -z "$NEXT" ]]; then
            NEXT="/"
        fi

        PARENT="$NEXT"
    done

    if [[ ! -d "$PARENT" ||
          ! -r "$PARENT" ||
          ! -x "$PARENT" ]]; then
        fail "Snapshot directory cannot be accessed."
    fi

    echo "Snapshot directory does not exist."
    echo "Snapshot creation required."
    exit 1
fi

if [[ ! -d "$SNAPSHOT_DIR" ]]; then
    fail "Snapshot path is not a directory."
fi

if [[ ! -r "$SNAPSHOT_DIR" ||
      ! -x "$SNAPSHOT_DIR" ]]; then
    fail "Snapshot directory is not accessible."
fi

shopt -s nullglob

for SNAPSHOT in "$SNAPSHOT_DIR"/clarke-genvm-"$TODAY"-*.tar.gz; do

    FILE_NAME="${SNAPSHOT##*/}"
    CHECKSUM="$SNAPSHOT.sha256"

    echo "Checking: $FILE_NAME"

    if [[ -L "$SNAPSHOT" || ! -f "$SNAPSHOT" ]]; then
        fail "Unsafe snapshot file type."
    fi

    if [[ ! -r "$SNAPSHOT" ]]; then
        fail "Snapshot archive is not readable."
    fi

    if [[ ! -s "$SNAPSHOT" ]]; then
        echo "Invalid or empty archive."
        continue
    fi

    if [[ -L "$CHECKSUM" ]]; then
        fail "Symbolic link checksum is not permitted."
    fi

    if [[ ! -e "$CHECKSUM" ]]; then
        echo "Checksum file missing."
        continue
    fi

    if [[ ! -f "$CHECKSUM" || ! -r "$CHECKSUM" ]]; then
        fail "Checksum file is not accessible."
    fi

    if [[ ! -s "$CHECKSUM" ]]; then
        echo "Checksum file is empty."
        continue
    fi

    HASH_LINE=$(sha256sum < "$SNAPSHOT") ||
        fail "Unable to calculate archive checksum."

    HASH="${HASH_LINE%% *}"

    EXPECTED="$HASH  $FILE_NAME"

    STORED=$(cat -- "$CHECKSUM") ||
        fail "Unable to read checksum file."

    if [[ "$EXPECTED" != "$STORED" ]]; then
        echo "Snapshot checksum mismatch."
        continue
    fi

    if ! gzip -t "$SNAPSHOT"; then
        echo "Gzip integrity verification failed."
        continue
    fi

    if ! tar -tzf "$SNAPSHOT" >/dev/null; then
        echo "Tar archive verification failed."
        continue
    fi

    if ! tar -xOzf "$SNAPSHOT" snapshot.json |
        jq -e '.version == 1 and .scopes == ["genvm"]' >/dev/null
    then
        echo "Snapshot metadata verification failed."
        continue
    fi

    echo "Today's snapshot exists and is valid."
    echo "Verified archive: $FILE_NAME"
    echo "No recovery required."

    exit 0

done

echo "No valid snapshot found for today."
echo "Snapshot creation required."

exit 1
