#!/usr/bin/env bash

# ierga Validator Toolkit
# Hardened Encrypted Recovery Backup Utility
# License: MIT

set +x
set -euo pipefail
umask 077

unset TAR_OPTIONS
unset GZIP

SOURCE_DIR="${GENLAYER_BACKUP_SOURCE_DIR:-$HOME}"
BACKUP_DIR="${GENLAYER_BACKUP_DIR:-$HOME/genlayer-backups}"
RECIPIENT_FILE="${GENLAYER_BACKUP_RECIPIENT_FILE:-$HOME/.config/genlayer-backup/recipient.txt}"
MANIFEST="${GENLAYER_BACKUP_MANIFEST:-$HOME/.config/genlayer-backup/manifest.txt}"

fail() {
    local CODE="$1"
    shift
    printf '%s\n' "$*" >&2
    exit "$CODE"
}

for cmd in age tar sha256sum mktemp flock date mkdir ln rm realpath stat; do
    command -v "$cmd" >/dev/null 2>&1 ||
        fail 2 "Missing dependency: $cmd"
done

SOURCE_DIR="${SOURCE_DIR%/}"
BACKUP_DIR="${BACKUP_DIR%/}"

if [[ ! -d "$SOURCE_DIR" ||
      -L "$SOURCE_DIR" ||
      ! -r "$SOURCE_DIR" ||
      ! -x "$SOURCE_DIR" ]]; then

    fail 2 "Unsafe or unavailable backup source directory."
fi

for FILE in "$RECIPIENT_FILE" "$MANIFEST"; do

    if [[ -L "$FILE" ||
          ! -f "$FILE" ||
          ! -s "$FILE" ||
          ! -r "$FILE" ]]; then

        fail 2 "Unsafe or unavailable backup configuration file."
    fi

    OWNER=$(stat -c '%u' -- "$FILE")
    MODE=$(stat -c '%a' -- "$FILE")

    if [[ "$OWNER" != "$EUID" ]] ||
        (( (8#$MODE & 0022) != 0 )); then

        fail 2 "Unsafe backup configuration permissions."
    fi

done

if [[ -L "$BACKUP_DIR" ]]; then
    fail 2 "Backup destination must not be a symbolic link."
fi

SOURCE_DIR=$(realpath -e -- "$SOURCE_DIR")
BACKUP_DIR=$(realpath -m -- "$BACKUP_DIR")
RECIPIENT_FILE=$(realpath -e -- "$RECIPIENT_FILE")
MANIFEST=$(realpath -e -- "$MANIFEST")

if [[ "$SOURCE_DIR" == "/" ||
      "$BACKUP_DIR" == "/" ||
      "$SOURCE_DIR" == "$BACKUP_DIR" ]]; then

    fail 2 "Unsafe backup directory configuration."
fi

RECIPIENTS=()

while IFS= read -r ENTRY || [[ -n "$ENTRY" ]]; do

    [[ -z "$ENTRY" || "$ENTRY" == \#* ]] && continue

    if [[ ! "$ENTRY" =~ ^age1[023456789acdefghjklmnpqrstuvwxyz]{58}$ ]]; then

        fail 2 "Unsupported or invalid encryption recipient."
    fi

    RECIPIENTS+=("-r" "$ENTRY")

done < "$RECIPIENT_FILE"

if (( ${#RECIPIENTS[@]} == 0 )); then
    fail 2 "No encryption recipients configured."
fi

PATHS=()
declare -A SEEN=()

while IFS= read -r ENTRY || [[ -n "$ENTRY" ]]; do

    [[ -z "$ENTRY" || "$ENTRY" == \#* ]] && continue

    case "$ENTRY" in
        /*|-*|.|..|./*|../*|*/../*|*/..|*/./*|*/.|*//*|*/)
            fail 2 "Unsafe manifest entry."
            ;;
    esac

    if [[ "$ENTRY" =~ [[:cntrl:]] ]]; then
        fail 2 "Invalid characters in manifest entry."
    fi

    if [[ -L "$SOURCE_DIR/$ENTRY" ||
          ! -e "$SOURCE_DIR/$ENTRY" ]]; then

        fail 2 "Unsafe or missing backup source."
    fi

    RESOLVED=$(realpath -e -- "$SOURCE_DIR/$ENTRY")

    if [[ "$RESOLVED" != "$SOURCE_DIR/$ENTRY" ]]; then
        fail 2 "Manifest entry contains an indirect path."
    fi

    if [[ "$RESOLVED" != "$SOURCE_DIR/"* ]]; then
        fail 2 "Manifest entry outside source directory."
    fi

    if [[ "$BACKUP_DIR" == "$RESOLVED" ||
          "$BACKUP_DIR" == "$RESOLVED/"* ||
          "$RESOLVED" == "$BACKUP_DIR/"* ]]; then

        fail 2 "Backup destination overlaps selected source."
    fi

    if [[ -n "${SEEN[$RESOLVED]+present}" ]]; then
        fail 2 "Duplicate manifest entry."
    fi

    SEEN["$RESOLVED"]=1
    PATHS+=("$ENTRY")

done < "$MANIFEST"

if (( ${#PATHS[@]} == 0 )); then
    fail 2 "No backup sources selected."
fi

mkdir -p -- "$BACKUP_DIR" ||
    fail 2 "Cannot create backup directory."

if [[ -L "$BACKUP_DIR" ||
      ! -d "$BACKUP_DIR" ||
      ! -w "$BACKUP_DIR" ||
      ! -x "$BACKUP_DIR" ]]; then

    fail 2 "Unsafe or inaccessible backup directory."
fi

OWNER=$(stat -c '%u' -- "$BACKUP_DIR")
MODE=$(stat -c '%a' -- "$BACKUP_DIR")

if [[ "$OWNER" != "$EUID" || "$MODE" != "700" ]]; then
    fail 2 "Backup directory must be owned by the executing user with mode 700."
fi

LOCK_FILE="$BACKUP_DIR/.backup.lock"

if [[ -L "$LOCK_FILE" ||
      ( -e "$LOCK_FILE" && ! -f "$LOCK_FILE" ) ]]; then

    fail 2 "Unsafe backup lock file."
fi

if [[ -e "$LOCK_FILE" ]]; then

    OWNER=$(stat -c '%u' -- "$LOCK_FILE")
    MODE=$(stat -c '%a' -- "$LOCK_FILE")
    LINKS=$(stat -c '%h' -- "$LOCK_FILE")

    if [[ "$OWNER" != "$EUID" ||
          "$MODE" != "600" ||
          "$LINKS" != "1" ]]; then

        fail 2 "Unsafe backup lock permissions."
    fi

fi

if ! { exec 9>>"$LOCK_FILE"; }; then
    fail 2 "Cannot open backup lock."
fi

LOCK_RESULT=0

flock -n -E 3 9 || LOCK_RESULT=$?

if (( LOCK_RESULT == 3 )); then
    fail 3 "Another backup process is running."
elif (( LOCK_RESULT != 0 )); then
    fail 2 "Backup lock error."
fi

TIMESTAMP=$(date +%Y%m%d-%H%M%S) ||
    fail 4 "Cannot generate backup timestamp."

NAME="genlayer-recovery-$TIMESTAMP.tar.gz.age"
ARCHIVE="$BACKUP_DIR/$NAME"

if [[ -e "$ARCHIVE" ||
      -L "$ARCHIVE" ||
      -e "$ARCHIVE.sha256" ||
      -L "$ARCHIVE.sha256" ]]; then

    fail 4 "Backup filename already exists."
fi

TEMP_ARCHIVE=""
TEMP_CHECKSUM=""
PUBLISHED_ARCHIVE=0
PUBLISHED_CHECKSUM=0
SUCCESS=0

cleanup() {
    [[ -z "$TEMP_ARCHIVE" ]] ||
        rm -f -- "$TEMP_ARCHIVE"

    [[ -z "$TEMP_CHECKSUM" ]] ||
        rm -f -- "$TEMP_CHECKSUM"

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

TEMP_ARCHIVE=$(mktemp "$BACKUP_DIR/.backup.XXXXXX.partial") ||
    fail 4 "Cannot create temporary archive."

TEMP_CHECKSUM=$(mktemp "$BACKUP_DIR/.checksum.XXXXXX.partial") ||
    fail 5 "Cannot create temporary checksum."

echo "=== ierga Hardened Encrypted Backup Utility ==="
echo "Encryption: native age recipients"
echo "Selected source entries: ${#PATHS[@]}"
echo "Creating encrypted backup..."

if ! tar -czf - -C "$SOURCE_DIR" -- "${PATHS[@]}" |
    age "${RECIPIENTS[@]}" -o "$TEMP_ARCHIVE"
then
    fail 4 "Backup encryption failed."
fi

if [[ ! -s "$TEMP_ARCHIVE" ]]; then
    fail 4 "Encrypted archive is empty."
fi

echo "Generating SHA-256 checksum..."

HASH_LINE=$(sha256sum < "$TEMP_ARCHIVE") ||
    fail 5 "Checksum generation failed."

HASH="${HASH_LINE%% *}"

if [[ ! "$HASH" =~ ^[a-f0-9]{64}$ ]]; then
    fail 5 "Invalid SHA-256 checksum."
fi

printf '%s  %s\n' "$HASH" "$NAME" > "$TEMP_CHECKSUM" ||
    fail 5 "Cannot write checksum."

ln -T -- "$TEMP_ARCHIVE" "$ARCHIVE" ||
    fail 5 "Archive publication failed."

PUBLISHED_ARCHIVE=1

ln -T -- "$TEMP_CHECKSUM" "$ARCHIVE.sha256" ||
    fail 5 "Checksum publication failed."

PUBLISHED_CHECKSUM=1

if ! (
    cd "$BACKUP_DIR"
    sha256sum -c -- "$NAME.sha256"
); then
    fail 5 "Backup checksum verification failed."
fi

SUCCESS=1

echo
echo "Encrypted backup successfully created."
echo "Archive: $ARCHIVE"
echo "Checksum: $ARCHIVE.sha256"
echo "Decryption verification must be performed separately."

exit 0
