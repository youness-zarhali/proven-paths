# net-04 results

Run on 2026-12-29 in eu-west-3, t4g.nano test hosts (Amazon Linux 2023, arm64), all tests from `app-a` in eu-west-3a. Pings only: 200 pings at 0.2 s per latency path, 10 pings with a 1 s timeout for reachability checks. Baseline values are the median of three runs. Addresses are shown in this experiment's default ranges; no IDs.

## Latency

| Path | Avg RTT | Jitter (mdev) | Loss |
| --- | --- | --- | --- |
| app-a → shared-a (10.20.1.10), same AZ, over peering | 0.191 ms | 0.014 ms | 0% |
| app-a → shared-b (10.20.2.10), cross-AZ, over peering | 0.685 ms | 0.036 ms | 0% |
| app-a → data-a (10.30.1.10), transitive attempt | no reply | — | 100% |
| app-a → data-a (10.30.1.10), direct peering | 0.168 ms | 0.027 ms | 0% |

The three baseline runs: same AZ 0.191 / 0.185 / 0.195 ms (mdev 0.023 / 0.012 / 0.014), cross-AZ 0.693 / 0.685 / 0.683 ms (mdev 0.055 / 0.013 / 0.036). Two of the three cross-AZ runs had a single sample above 1 ms.

## Failure modes

| # | Setup | Result |
| --- | --- | --- |
| 2 | `create_return_routes = false` | app-a → shared-a: 100% packet loss (10/10). Shared's route table has only `10.20.0.0/16 local` and `10.30.0.0/16 → pcx-shared-data`; no route back to 10.10.0.0/16. Both connections `active`. |
| 3 | `transitive_attempt = true` | `terraform apply` accepted both routes, no error or warning; both `active` in the route tables. app-a → data-a: 100% packet loss (10/10). |
| 4 | `direct_app_data = true` | app-a → data-a: 0% loss, 0.168 ms avg (200/200). 3 active peering connections. |
| 5 | `overlap_demo = true` | `terraform plan` fails: "Requester and accepter CIDR blocks overlap. VPC peering does not support overlapping CIDRs, even partially." (10.10.128.0/17 against 10.10.0.0/16). Nothing created. |
