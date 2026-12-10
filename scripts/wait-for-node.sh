#!/usr/bin/env bash

# ierga Validator Toolkit
# Hardened Node Readiness Utility
# License: MIT

set -euo pipefail
umask 077

ENDPOINT="${GENLAYER_OPS_URL:-http://127.0.0.1:9153}"
ENDPOINT="${ENDPOINT%/}"

SERVICE="${GENLAYER_NODE_SERVICE:-genlayer-node.service}"

MAX_ATTEMPTS="${GENLAYER_READY_ATTEMPTS:-60}"
INTERVAL="${GENLAYER_READY_INTERVAL:-10}"
MAX_BLOCKS="${GENLAYER_MAX_BLOCKS_BEHIND:-2}"

fail() {
    echo "$*" >&2
    exit 2
}

for cmd in curl jq systemctl awk sleep; do

    if ! command -v "$cmd" >/dev/null 2>&1; then
        fail "Missing dependency: $cmd"
    fi

done

if [[ "$ENDPOINT" != "http://127.0.0.1:9153" ]]; then

    fail "Local operations endpoint required."

fi

if [[ ! "$SERVICE" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.@-]*\.service$ ||
      "${#SERVICE}" -gt 255 ]]; then

    fail "Invalid systemd service name."

fi

if [[ ! "$MAX_ATTEMPTS" =~ ^[1-9][0-9]{0,3}$ ||
      ! "$INTERVAL" =~ ^[1-9][0-9]{0,3}$ ||
      ! "$MAX_BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then

    fail "Invalid readiness configuration."

fi

echo "=== ierga Hardened Node Readiness Utility ==="
echo "Mode: read-only"
echo "Service: $SERVICE"
echo "Endpoint: $ENDPOINT"
echo "Maximum attempts: $MAX_ATTEMPTS"
echo "Retry interval: ${INTERVAL}s"
echo "Maximum blocks behind: $MAX_BLOCKS"
echo

for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do

    echo "Readiness check $attempt/$MAX_ATTEMPTS"

    SERVICE_RESULT=0

    systemctl is-active --quiet -- "$SERVICE" ||
        SERVICE_RESULT=$?

    case "$SERVICE_RESULT" in

        0)
            ;;

        3)
            echo "Node service is not active."
            ;;

        4)
            fail "Node service not found."
            ;;

        *)
            fail "Unable to determine node service status."
            ;;

    esac

    if (( SERVICE_RESULT == 0 )); then

        if ! HEALTH=$(curl -q --noproxy '*' -fsS \
            --connect-timeout 3 \
            --max-time 5 \
            "$ENDPOINT/health"); then

            echo "Operations endpoint unavailable."

        elif ! jq -e -s '
            length == 1 and
            (.[0] |
                type == "object" and
                (.status | type == "string") and
                (.conditions | type == "object") and
                (.conditions | length > 0) and
                all(.conditions[];
                    type == "object" and
                    (.state | type == "string")
                )
            )
        ' <<< "$HEALTH" >/dev/null; then

            echo "Invalid health response."

        elif ! jq -e '
            .status == "healthy" and
            all(.conditions[]; .state == "healthy")
        ' <<< "$HEALTH" >/dev/null; then

            echo "Node health conditions not satisfied."

        elif ! METRICS=$(curl -q --noproxy '*' -fsS \
            --connect-timeout 3 \
            --max-time 5 \
            "$ENDPOINT/metrics"); then

            echo "Node metrics unavailable."

        elif [[ -z "${METRICS//[[:space:]]/}" ]]; then

            echo "Metrics response is empty."

        else

            BLOCKS=$(awk '
                /^genlayer_node_blocks_behind[{ \t]/ {

                    count++
                    line=$0

                    if (line ~ /^genlayer_node_blocks_behind\{/) {

                        if (!sub(/^genlayer_node_blocks_behind\{.*\}[ \t]+/, "", line))
                            invalid=1

                    } else {

                        sub(/^genlayer_node_blocks_behind[ \t]+/, "", line)

                    }

                    sub(/[ \t]+$/, "", line)

                    fields=split(line, parts, /[ \t]+/)

                    if (fields < 1 || fields > 2)
                        invalid=1

                    if (fields == 2 && parts[2] !~ /^-?[0-9]+$/)
                        invalid=1

                    value=parts[1]

                }

                END {

                    if (count == 1 && !invalid)
                        print value

                }
            ' <<< "$METRICS") ||
                fail "Unable to process synchronization metrics."

            if [[ ! "$BLOCKS" =~ ^(0|[1-9][0-9]{0,8})$ ]]; then

                echo "Synchronization metric missing or invalid."

            elif (( BLOCKS > MAX_BLOCKS )); then

                echo "Chain synchronization threshold exceeded."
                echo "Blocks behind: $BLOCKS"

            else

                echo
                echo "Node service is active."
                echo "All reported health conditions passed."
                echo "Blocks behind: $BLOCKS"
                echo "Node is ready."

                exit 0

            fi

        fi

    fi

    if (( attempt < MAX_ATTEMPTS )); then

        echo "Retrying in ${INTERVAL}s..."

        sleep "$INTERVAL" ||
            fail "Readiness retry interrupted."

    fi

done

echo "Node readiness timeout." >&2

exit 1
