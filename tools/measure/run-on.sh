#!/usr/bin/env bash
# Run a command on a private instance through its VPC's EC2 Instance Connect Endpoint.
# A throwaway SSH key is pushed for 60 s; nothing stays on the instance.
#
# Usage: run-on.sh <instance-id> <command...>
set -euo pipefail

ID="$1"; shift
REGION="${AWS_REGION:-eu-west-3}"
KEY="$(mktemp -u "${TMPDIR:-/tmp}/run-on-XXXX")"
ssh-keygen -q -t ed25519 -N "" -f "$KEY"
trap 'rm -f "$KEY" "$KEY.pub"' EXIT

aws ec2-instance-connect send-ssh-public-key --region "$REGION" \
  --instance-id "$ID" --instance-os-user ec2-user \
  --ssh-public-key "file://$KEY.pub" >/dev/null

ssh -i "$KEY" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
  -o ConnectTimeout=20 \
  -o ProxyCommand="aws ec2-instance-connect open-tunnel --region $REGION --instance-id %h" \
  "ec2-user@$ID" "$@"
