# 0004: Connect a small, stable set of VPCs with VPC peering

- **Status:** accepted
- **Date:** 2026-12-29
- **Experiment:** [net-04 peering transitivity](../../experiments/net-04-peering-transitivity)

## Context

The platform has three VPCs (app, shared, data) in eu-west-3, in one account. Traffic is east-west only. There is no on-premises network, no shared egress and no central inspection yet.

## Options

1. **VPC peering**, one connection per pair of VPCs that talk to each other.
2. **Transit Gateway** as a hub, with one attachment per VPC.
3. **PrivateLink** per service, exposing individual services instead of connecting networks.

## Decision

Use VPC peering, managed by `modules/network/vpc-peering`, which creates the routes on both sides of each connection and rejects overlapping CIDRs at plan time.

Peering stays the default only while all of these hold:

- five VPCs or fewer, in one Region;
- no VPC needs to reach another VPC's NAT gateway, VPN, Direct Connect or endpoints (no edge-to-edge routing);
- no requirement to inspect or segment east-west traffic in one place.

## Evidence

From [net-04](../../experiments/net-04-peering-transitivity/results.md), 2026-12-29, 200 pings per path, median of 3 runs:

- Same-AZ round trips over peering stayed under 0.2 ms; crossing an AZ added about 0.5 ms, and it's the only billed path. Latency is not a reason to avoid peering.
- Transitive routes were accepted by AWS and showed `active`, but no packet arrived. A missing return route behaved the same way. Both failures are silent, so the guardrails live in the module.

## Consequences

- No hourly cost; same-AZ traffic is free, cross-AZ traffic pays the standard inter-AZ rate in each direction.
- Every new VPC needs a connection to each VPC it talks to, with routes on both sides: n(n−1)/2 connections for a full mesh.
- Shared services can't become a hub for egress, VPN, inspection or endpoints.
- Chatty pairs should sit in the same AZ ID (compare AZ IDs, not names, across accounts).

## What would change my mind

- On-premises connectivity, shared egress or central inspection becomes a requirement.
- A fourth or fifth VPC needs to reach more than one other VPC, or new VPCs arrive faster than peerings can be reviewed.
- Then: supersede this record with a Transit Gateway decision and migrate as a planned change.
