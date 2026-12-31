# net-02 results

Run on 2026-12-29 in eu-west-3, 2 AZs, t4g.nano hosts. Probe: one HTTPS call per second to `https://checkip.amazonaws.com`, 2 s timeout. Addresses are shown in this experiment's default ranges (app-a 10.0.16.10, app-b 10.0.32.10); no IDs or public IPs.

## AZ a lost

| Layout | app-b during the loss | Trials |
| --- | --- | --- |
| Single NAT gateway (AZ a) | the next call failed, 0.40–0.6 s after the route change; every call after that failed | 3 |
| One NAT per AZ | 43/43 calls succeeded | 1 |
| Regional NAT gateway | 44/44 calls succeeded (route removed in AZ a only) | 1 |

Single NAT gateway, trial 2, app-b's probe around the route change (routes removed at 18:37:11.43):

```
2026-12-29T18:37:09.760Z OK 200 0.063002
2026-12-29T18:37:10.832Z OK 200 0.062389
2026-12-29T18:37:11.904Z FAIL 000 2.001427
2026-12-29T18:37:14.913Z FAIL 000 2.001472
2026-12-29T18:37:17.922Z FAIL 000 2.001432
```

Restoring the routes brought egress back on the next call (0.47 s after the route was created).

## Timings

| Event | Time |
| --- | --- |
| Zonal NAT gateway creation | 1 min 44 s (both) |
| Regional NAT gateway creation | 2 min 46 s, already serving both AZs (one AWS-allocated public IP per AZ) |
| First successful call after routes pointed at the regional gateway | 22–27 s |
| Zonal → regional in one apply: app-b without egress | 2 min 55 s |
| Zonal NAT gateway deletion | 1 min 0 s and 1 min 41 s |
| Regional NAT gateway deletion | 1 min 10 s |
