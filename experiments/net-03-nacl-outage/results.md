# net-03 results

Run on 2026-12-29 in eu-west-3a, t4g.nano hosts. 100 HTTPS calls from app-a (10.0.16.10) to `https://checkip.amazonaws.com` with a 5 s timeout, then one HTTP call from alb-a (10.0.0.10) to app-a:8080. Addresses are shown in this experiment's default ranges; no IDs.

| Private subnet NACL | Outbound HTTPS | Time to failure | Inbound from the load balancer tier |
| --- | --- | --- | --- |
| Default NACL | 100/100 | — | works (200) |
| Published (replies from 10.0.0.0/16 only) | 0/100 | 5.0 s, every call (timeout) | works (200) |
| Fixed (replies 1024–65535 from 0.0.0.0/0) | 100/100 | — | works (200) |

The failing call, from app-a with the published NACL:

```
$ curl -sS -m 5 -o /dev/null https://checkip.amazonaws.com
curl: (28) Connection timed out after 5001 milliseconds
```

With `-v`, curl tries the endpoint's addresses one after another and gets nothing back: the SYN leaves through the NAT gateway, the SYN-ACK is dropped at the private subnet's edge.

## Two rules, one key

The first version's security module keyed security group rules as `<group>-ingress-<from>-<to>`. Two HTTPS rules from different sources on the same group make `terraform plan` fail (reproduced with a mocked provider, no AWS):

```
Error: Duplicate object key

Two different items produced the key "web-sg-ingress-443-443" in this 'for'
expression. If duplicates are expected, use the ellipsis (...) after the
value expression to enable grouping by key.
```

`network/security-groups` keys rules by description and refuses duplicate descriptions at plan time.
