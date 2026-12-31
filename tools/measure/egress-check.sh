#!/usr/bin/env bash
# Outbound HTTPS from a private instance: N calls, one line each, then a summary.
#
# Usage: egress-check.sh <instance-id> [count=100] [timeout_s=5] [url]
set -euo pipefail

ID="$1"
COUNT="${2:-100}"
TIMEOUT="${3:-5}"
URL="${4:-https://checkip.amazonaws.com}"

"$(dirname "$0")/run-on.sh" "$ID" bash -s -- "$COUNT" "$TIMEOUT" "$URL" <<'REMOTE'
count=$1 timeout=$2 url=$3 ok=0
for i in $(seq 1 "$count"); do
  r=$(curl -s -o /dev/null -m "$timeout" -w '%{http_code} %{time_total}' "$url") || true
  code=${r%% *}
  [ "$code" = "200" ] && ok=$((ok + 1))
  echo "$(date -u +%FT%T.%3NZ) $i $r"
done
echo "SUMMARY ok=$ok total=$count timeout=${timeout}s url=$url"
REMOTE
