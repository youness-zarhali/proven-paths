#!/usr/bin/env bash
# Latency across peering connections, pings only. Used by this experiment only.
# Run it from this folder: it reads `terraform output hosts`.
#
# Usage: ./measure.sh [label]
set -euo pipefail

LABEL="${1:-run}"
RUN_ON="$(dirname "$0")/../../tools/measure/run-on.sh"
OUT="results/$(date +%Y%m%d-%H%M%S)-${LABEL}.txt"
mkdir -p results

HOSTS_JSON="$(terraform output -json hosts)"
host_id() { jq -r --arg v "$1" --arg h "$2" '.[$v][$h].id' <<<"$HOSTS_JSON"; }
host_ip() { jq -r --arg v "$1" --arg h "$2" '.[$v][$h].private_ip' <<<"$HOSTS_JSON"; }

APP_A="$(host_id app app-a)"
SHARED_A_IP="$(host_ip shared shared-a)"
SHARED_B_IP="$(host_ip shared shared-b)"
DATA_A_IP="$(host_ip data data-a)"

log() { echo -e "$*" | tee -a "$OUT"; }

log "# net-04 measurements: $LABEL ($(date -u +%FT%TZ))"
log "Source: app-a ($(host_ip app app-a), eu-west-3a)\n"

log "## 1. Latency over peering, same AZ (app-a -> shared-a $SHARED_A_IP)"
"$RUN_ON" "$APP_A" "ping -c 200 -i 0.2 -q $SHARED_A_IP" | tee -a "$OUT"

log "\n## 2. Latency over peering, cross-AZ (app-a -> shared-b $SHARED_B_IP)"
"$RUN_ON" "$APP_A" "ping -c 200 -i 0.2 -q $SHARED_B_IP" | tee -a "$OUT"

log "\n## 3. app -> data (no direct peering unless direct_app_data = true)"
"$RUN_ON" "$APP_A" "ping -c 10 -W 1 -q $DATA_A_IP" | tee -a "$OUT" || log "(no reply: exit $?)"

log "\nSaved to $OUT"
