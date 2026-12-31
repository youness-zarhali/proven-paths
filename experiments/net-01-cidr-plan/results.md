# net-01 results

Run on 2026-12-29 in eu-west-3. Addresses are shown in this experiment's default ranges; no IDs.

## The plan

| Plan | Subnets | Reserved by AWS | Usable |
| --- | --- | --- | --- |
| First version: /21 public, /21 private, 3 AZs | 6 | 30 | 12,258 |
| New plan, one VPC: /24 public, /20 private, /28 transit, 2 AZs | 6 | 30 | 8,706 |
| Whole new plan: 3 environments × 3 VPCs | 54 | 270 | 78,354 |

No overlap across the 9 VPCs (`vpc_overlaps = []`).

## Deployed layouts (`AvailableIpAddressCount`, nothing else deployed)

| Subnet | Size | Usable | Available |
| --- | --- | --- | --- |
| published public 10.0.0.0/21, 10.0.8.0/21, 10.0.16.0/21 | 2,048 | 2,043 | 2,043 each |
| published private 10.0.24.0/21, 10.0.32.0/21, 10.0.40.0/21 | 2,048 | 2,043 | 2,043 each |
| plan public 10.0.0.0/24, 10.0.1.0/24 | 256 | 251 | 251 each |
| plan transit 10.0.2.0/28, 10.0.2.16/28 | 16 | 11 | 11 each |
| plan private 10.0.16.0/20, 10.0.32.0/20 | 4,096 | 4,091 | 4,091 each |

AWS keeps exactly 5 addresses per subnet whatever its size. With no workload deployed, 0 addresses are used: a public subnet only ever holds NAT gateways (one address each) and load balancer nodes.

## Overlap

Two VPCs, both 10.0.0.0/16, and a peering request between them:

```
Error: waiting for EC2 VPC Peering Connection (pcx-…) create: unexpected state 'failed',
wanted target 'active, pending-acceptance'. last error: Failed due to incorrect VPC-ID,
Account ID, overlapping CIDR range, or VPC Encryption Control posture
```

The request is created, then moves to `failed` within seconds. A failed request can't be deleted; AWS removes it after a while.
