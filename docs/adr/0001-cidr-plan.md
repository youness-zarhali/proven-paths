# 0001: Carve every VPC from a per-environment block with an index

- **Status:** accepted
- **Date:** 2026-12-29
- **Experiment:** [net-01 CIDR plan](../../experiments/net-01-cidr-plan)

## Context

A VPC's primary CIDR can never change, and two networks with overlapping ranges can never be routed to each other: peering, transit gateway and VPN all refuse it. Nothing warns on day one; the console accepts the same CIDR every time.

## Options

1. Type CIDRs by hand per VPC, reviewed in pull requests.
2. **Derive every CIDR from one root and an index**, in Terraform, with validation.
3. Amazon VPC IPAM pools per environment.

## Decision

- 10.0.0.0/8 is split into one /12 per environment: prod 10.0.0.0/12, nonprod 10.16.0.0/12, shared 10.32.0.0/12; 10.48.0.0 and up stays in reserve.
- Each VPC is a /16 at a fixed index inside its environment block (`modules/network/ip-plan`). Terraform refuses two VPCs with the same index.
- Inside a VPC: one /24 public subnet per AZ (load balancers and NAT only), one /28 transit subnet per AZ (transit gateway attachments), one /20 private subnet per AZ (workloads).
- Pods on EKS get a secondary range from 100.64.0.0/10, never routed outside the VPC.
- Experiments use their own documented ranges, isolated from the plan and from each other; only real stacks take an index from the plan.

## Evidence

From [net-01](../../experiments/net-01-cidr-plan/results.md), 2026-12-29:

- AWS reserves 5 addresses in every subnet, from /28 to /21. The whole plan (3 environments × 3 VPCs, 54 subnets) gives up 270 addresses and keeps 78,354 usable.
- Two VPCs with the same CIDR can't be peered: the request goes to `failed` within seconds.
- No overlap across the 9 VPCs of the plan, checked at plan time and in tests.

## Consequences

- Overlaps can only happen if two people pick the same index, and validation catches that at plan time.
- Changing an index replaces the VPC: a CIDR change in a plan is a review red flag.
- The plan lives in Git; it has to be the only place new VPCs get their range.

## What would change my mind

- A second team creating VPCs, or several accounts: move the plan into IPAM pools per environment.
- On-premises already using most of 10.0.0.0/8: size VPCs from real numbers instead of a /16 each.
