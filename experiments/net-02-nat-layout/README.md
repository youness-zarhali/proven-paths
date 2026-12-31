# net-02: one NAT gateway or one per AZ

**Question:** one NAT gateway, or one per AZ, and what does each choice cost when an AZ fails?

Article: *One NAT Gateway or One per AZ: What It Costs to Survive an AZ Failure* (AWS Networking, Measured, part 2, revised). Decision: [ADR 0002](../../docs/adr/0002-nat-layout-per-environment.md).

![NAT gateway layouts](diagram.png)

## What it builds

- One VPC with a public /24 and a private /20 per AZ in 2 AZs ([`network/ip-plan`](../../modules/network/ip-plan), [`network/vpc`](../../modules/network/vpc)), an internet gateway and NAT gateways per `nat_layout`: `single`, `per_az` or `regional`.
- `app-a` and `app-b` (t4g.nano) in the private subnets, reached through an EC2 Instance Connect Endpoint ([`testing/probe-hosts`](../../modules/testing/probe-hosts)).
- An egress probe on each host ([`egress-check/user-data.sh`](egress-check/user-data.sh)): one HTTPS call per second to `https://checkip.amazonaws.com`, logged to `/var/log/egress-probe.log` with the UTC time.
- `failed_azs = ["eu-west-3a"]` simulates losing AZ a: Terraform removes the routes that go through AZ a's NAT gateway.

## Cost

NAT gateways ($0.05 per hour and per GB in eu-west-3, Dec 2026; a regional one is billed per AZ-hour), their public IPv4 addresses ($0.005 per hour), two t4g.nano. The measured run (37 minutes, about 0.9 NAT gateway-hours) cost about $0.06. Destroy it the same day.

## Run it

```bash
terraform init
terraform apply -var-file=envs/dev.tfvars                 # nat_layout = "single"
../../tools/measure/run-on.sh <app-b-id> 'tail -f /var/log/egress-probe.log'

terraform apply -var-file=envs/dev.tfvars -var 'failed_azs=["eu-west-3a"]'    # AZ a lost
terraform apply -var-file=envs/prod.tfvars -var 'failed_azs=["eu-west-3a"]'   # same loss, per_az
terraform destroy -var-file=envs/dev.tfvars
```

To move from zonal to regional NAT without an egress gap, apply in two steps (create the regional gateway and repoint the routes, then remove the zonal ones): a single apply deletes the zonal gateways while the regional one is still being created.

Results: [results.md](results.md).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.6.0 |
| aws | ~> 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| hosts | ../../modules/testing/probe-hosts | n/a |
| plan | ../../modules/network/ip-plan | n/a |
| vpc | ../../modules/network/vpc | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| lab\_tags | Tags that identify the lab and when it can be deleted. Applied to every resource through the provider's default\_tags. | <pre>object({<br/>    owner        = string<br/>    delete_after = string<br/>  })</pre> | n/a | yes |
| azs | Two AZs: app-a runs in the first, app-b in the second | `list(string)` | <pre>[<br/>  "eu-west-3a",<br/>  "eu-west-3b"<br/>]</pre> | no |
| extra\_tags | Extra tags required by your account (set them in terraform.tfvars, not in code) | `map(string)` | `{}` | no |
| failed\_azs | Simulated AZ failure: routes through a NAT gateway in these AZs are removed | `list(string)` | `[]` | no |
| nat\_layout | single (dev), per\_az (prod) or regional | `string` | `"single"` | no |
| region | AWS Region for the lab | `string` | `"eu-west-3"` | no |
| vpc\_cidr | VPC CIDR; subnets come from the part 1 plan (public /24, private /20 per AZ) | `string` | `"10.0.0.0/16"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| hosts | app-a and app-b: id, private IP, AZ |
| nat\_gateways | NAT gateway ids |
| nat\_routes | Private AZ => AZ of the NAT gateway it uses; a missing AZ has no egress |
<!-- END_TF_DOCS -->
