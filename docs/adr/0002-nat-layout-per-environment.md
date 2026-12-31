# 0002: One NAT gateway in dev, one per AZ (or regional) in production

- **Status:** accepted
- **Date:** 2026-12-29
- **Experiment:** [net-02 NAT layout](../../experiments/net-02-nat-layout)

## Context

Private subnets need egress. A zonal NAT gateway lives in one AZ: if every private route table points at it, losing that AZ cuts egress in every AZ. One NAT gateway per AZ removes that dependency and costs one more hourly charge per AZ. Since November 2025, a regional NAT gateway spans AZs on its own.

## Options

1. **Single NAT gateway** for the VPC.
2. **One zonal NAT gateway per AZ**, each private route table pointing at its own AZ's gateway.
3. **Regional NAT gateway** (auto mode).

## Decision

- `nat_layout` is a variable per environment (`modules/network/vpc`): `single` in dev and sandboxes, `per_az` in production.
- S3 and DynamoDB gateway endpoints everywhere, before sizing NAT.
- The regional NAT gateway is the candidate to replace `per_az` in production, after a planned migration (see consequences).

## Evidence

From [net-02](../../experiments/net-02-nat-layout/results.md), 2026-12-29, 2 AZs, one HTTPS call per second from each AZ:

- With a single NAT gateway, the other AZ lost egress on its next call (0.4–0.6 s, 3 trials). One NAT per AZ and the regional NAT gateway lost no call (43/43 and 44/44).
- A regional NAT gateway is billed per AZ-hour: with 2 AZs it costs the same as one zonal gateway per AZ ($73 a month in eu-west-3).
- Switching from zonal to regional in one `terraform apply` cut egress for 2 min 55 s. Migrate in two steps.

## Consequences

- Dev accepts that one AZ failure takes its egress down everywhere.
- Production pays one hourly charge per AZ, and no inter-AZ data for egress.
- A move to regional NAT is a two-step change: create the regional gateway and repoint the routes first, then remove the zonal gateways.

## What would change my mind

- Partners that allow-list fixed egress IPs per AZ: keep zonal gateways with our own Elastic IPs.
- Private NAT needs (regional NAT doesn't support it).
- More than a handful of VPCs: central egress through a transit gateway.
