#!/usr/bin/env bash
# The article's test: 100 HTTPS calls from app-a with a 5 s timeout, then one inbound call from alb-a.
# Run it from this folder after `terraform apply`.
set -euo pipefail

TOOLS="$(dirname "$0")/../../../tools/measure"
HOSTS="$(terraform output -json hosts)"
APP_A="$(jq -r '."app-a".id' <<<"$HOSTS")"
APP_A_IP="$(jq -r '."app-a".private_ip' <<<"$HOSTS")"
ALB_A="$(jq -r '."alb-a".id' <<<"$HOSTS")"

echo "## Outbound: app-a -> https://checkip.amazonaws.com"
"$TOOLS/egress-check.sh" "$APP_A" 100 5

echo "## Inbound: alb-a -> app-a:8080"
"$TOOLS/run-on.sh" "$ALB_A" "curl -s -o /dev/null -m 5 -w '%{http_code} %{time_total}\n' http://$APP_A_IP:8080/ || echo 'FAIL timeout'"
