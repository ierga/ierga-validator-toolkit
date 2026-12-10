#!/usr/bin/env bash

# ierga Validator Toolkit
# Encrypted Recovery Backup Utility
# License: MIT

set +x
set -euo pipefail
umask 077

SOURCE_DIR="${GENLAYER_BACKUP_SOURCE_DIR:-$HOME}"
BACKUP_DIR="${GENLAYER_BACKUP_DIR:-$HOME/genlayer-backups}"
RECIPIENT_FILE="${GENLAYER_BACKUP_RECIPIENT_FILE:-$HOME/.config/genlayer-backup/recipient.txt}"
MANIFEST="${GENLAYER_BACKUP_MANIFEST:-$HOME/.config/genlayer-backup/manifest.txt}"

for cmd in age tar sha256sum mktemp flock date mkdir ln rm realpath; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Missing dependency: $cmd" >&2
        exit 2
    fi
done

if [[ ! -d "$SOURCE_DIR" ]]; then
    echo "Backup source directory unavailable." >&2
    exit 2
fi

if [[ ! -f "$RECIPIENT_FILE" || ! -s "$RECIPIENT_FILE" || ! -r "$RECIPIENT_FILE" ]]; then
    echo "Encryption recipient file unavailable." >&2
    exit 2
fi

if [[ ! -f "$MANIFEST" || ! -s "$MANIFEST" || ! -r "$MANIFEST" ]]; then
    echo "Backup manifest unavailable." >&2
    exit 2
fi

SOURCE_DIR=$(realpath -e -- "$SOURCE_DIR")
MANIFEST=$(realpath -e -- "$MANIFEST")
RECIPIENT_FILE=$(realpath -e -- "$RECIPIENT_FILE")
BACKUP_DIR=$(realpath -m -- "$BACKUP_DIR")

PATHS=()

while IFS= read -r ENTRY || [[ -n "$ENTRY" ]]; do

    [[ -z "$ENTRY" || "$ENTRY" == \#* ]] && continue

    case "$ENTRY" in
        /*|-*|.|..|../*|*/../*|*/..)
            echo "Unsafe manifest entry." >&2
            exit 2
            ;;
    esac

    if [[ ! -e "$SOURCE_DIR/$ENTRY" ]]; then
        echo "Required backup source missing." >&2
        exit 2
    fi

    RESOLVED=$(realpath -e -- "$SOURCE_DIR/$ENTRY")

    if [[ "$RESOLVED" != "${SOURCE_DIR%/}/"* ]]; then
        echo "Manifest entry outside source directory." >&2
        exit 2
    fi

    if [[ "$BACKUP_DIR" == "$RESOLVED" ||
          "$BACKUP_DIR" == "$RESOLVED/"* ]]; then
        echo "Backup destination overlaps selected source." >&2
        exit 2
    fi

    PATHS+=("$ENTRY")

done < "$MANIFEST"

if (( ${#PATHS[@]} == 0 )); then
    echo "No backup sources selected." >&2
    exit 2
fi

if ! mkdir -p -- "$BACKUP_DIR"; then
    echo "Cannot create backup directory." >&2
    exit 2
fi

if ! { exec 9>"$BACKUP_DIR/.backup.lock"; }; then
    echo "Cannot open backup lock." >&2
    exit 2
fi

LOCK_RESULT=0
flock -n -E 3 9 || LOCK_RESULT=$?

if (( LOCK_RESULT == 3 )); then
    echo "Another backup process is running." >&2
    exit 3
elif (( LOCK_RESULT != 0 )); then
    echo "Backup lock error." >&2
    exit 2
fi

NAME="genlayer-recovery-$(date +%Y%m%d-%H%M%S).tar.gz.age"
ARCHIVE="$BACKUP_DIR/$NAME"

if [[ -e "$ARCHIVE" || -e "$ARCHIVE.sha256" ]]; then
    echo "Backup filename already exists." >&2
    exit 4
fi

TEMP_ARCHIVE=""
TEMP_CHECKSUM=""
PUBLISHED_ARCHIVE=0
PUBLISHED_CHECKSUM=0
SUCCESS=0

cleanup() {
    [[ -z "$TEMP_ARCHIVE" ]] || rm -f -- "$TEMP_ARCHIVE"
    [[ -z "$TEMP_CHECKSUM" ]] || rm -f -- "$TEMP_CHECKSUM"

    if (( SUCCESS == 0 )); then
        if (( PUBLISHED_CHECKSUM == 1 )); then
            rm -f -- "$ARCHIVE.sha256"
        fi
        if (( PUBLISHED_ARCHIVE == 1 )); then
            rm -f -- "$ARCHIVE"
        fi
    fi
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

TEMP_ARCHIVE=$(mktemp "$BACKUP_DIR/.backup.XXXXXX.partial")
TEMP_CHECKSUM=$(mktemp "$BACKUP_DIR/.checksum.XXXXXX.partial")

echo "=== ierga Encrypted Backup Utility ==="
echo "Encryption: age recipient-based"
echo "Selected source entries: ${#PATHS[@]}"
echo "Creating encrypted backup..."

if ! tar -czf - -C "$SOURCE_DIR" -- "${PATHS[@]}" |
    age -R "$RECIPIENT_FILE" -o "$TEMP_ARCHIVE"
then
    echo "Backup encryption failed." >&2
    exit 4
fi

if [[ ! -s "$TEMP_ARCHIVE" ]]; then
    echo "Encrypted archive is empty." >&2
    exit 4
fi

echo "Generating SHA-256 checksum..."

if ! HASH_LINE=$(sha256sum < "$TEMP_ARCHIVE"); then
    echo "Checksum generation failed." >&2
    exit 5
fi

HASH="${HASH_LINE%% *}"

printf '%s  %s\n' "$HASH" "$NAME" > "$TEMP_CHECKSUM"

if ! ln -T -- "$TEMP_ARCHIVE" "$ARCHIVE"; then
    echo "Archive publication failed." >&2
    exit 5
fi

PUBLISHED_ARCHIVE=1

if ! ln -T -- "$TEMP_CHECKSUM" "$ARCHIVE.sha256"; then
    echo "Checksum publication failed." >&2
    exit 5
fi

PUBLISHED_CHECKSUM=1

if ! (
    cd "$BACKUP_DIR"
    sha256sum -c -- "$NAME.sha256"
); then
    echo "Backup checksum verification failed." >&2
    exit 5
fi

SUCCESS=1

echo
echo "Encrypted backup successfully created."
echo "Archive: $ARCHIVE"
echo "Checksum: $ARCHIVE.sha256"
echo "Decryption verification must be performed separately."

exit 0
