# 0003: Filter with security groups that reference each other; keep the default NACL

- **Status:** accepted
- **Date:** 2026-12-29
- **Experiment:** [net-03 NACL outage](../../experiments/net-03-nacl-outage)

## Context

The first version of this platform's security module shipped a custom NACL on private subnets that allowed return traffic only from the VPC range. Replies through a NAT gateway keep the internet server's address, so every outbound call from those subnets timed out. The same module also keyed security group rules by direction and ports, so two rules on the same ports from different sources made `terraform plan` fail.

## Options

1. Custom NACLs per subnet plus security groups by CIDR.
2. **Security groups that reference each other by tier, default NACL everywhere.**
3. Security groups plus coarse custom NACLs owned by the platform team.

## Decision

- Tiers (load balancer → app → database) are security groups that reference each other (`modules/network/security-groups`), using the standalone `aws_vpc_security_group_*_rule` resources, one per rule, keyed by description.
- CIDR rules only for traffic from outside the platform (for example HTTPS from the internet to the load balancer tier).
- Every subnet keeps the VPC's default NACL. A custom NACL exists only as a tested emergency-deny runbook.

## Evidence

From [net-03](../../experiments/net-03-nacl-outage/results.md), 2026-12-29, 100 HTTPS calls with a 5 s timeout:

- The published private NACL (replies allowed from the VPC range only) failed 100 of 100 outbound calls, each after the full 5 s timeout. Inbound kept working, so nothing looked broken from the outside.
- Allowing replies on 1024–65535 from 0.0.0.0/0 fixed it (100/100). Security groups alone never needed that rule.
- The old rule keys collided at plan time (`Duplicate object key`); keys built from group and description don't.

## Consequences

- No stateless return rules to forget; security groups accept replies to connections the instance opened.
- Moving a tier to new subnets doesn't touch its peers' rules.
- An emergency subnet-level deny is a NACL change that has to be rehearsed, not improvised.

## What would change my mind

- An audit requirement for a subnet boundary no application change can weaken: a coarse custom NACL, owned by the platform team, with the return rule above.
- IP blocklists or rate limits: AWS WAF or Network Firewall, not NACLs.
