# net-04: VPC peering transitivity

**Question:** three VPCs, two peering connections, routes everywhere, and both connections `active`. Why can't the first VPC reach the third, and what does peering cost in latency?

Article: *VPC Peering Stops Being Simple at the Third VPC* (AWS Networking, Measured, part 4; link added on publication). Decision: [ADR 0004](../../docs/adr/0004-vpc-peering-below-n-vpcs.md).

![VPC peering lab architecture](diagram.png)

```
app (10.10.0.0/16) <--pcx--> shared (10.20.0.0/16) <--pcx--> data (10.30.0.0/16)
   app-a (3a)                 shared-a (3a), shared-b (3b)       data-a (3a)
```

## What it builds

- Three VPCs with private subnets only ([`network/vpc`](../../modules/network/vpc)).
- Two peering connections with routes on both sides ([`network/vpc-peering`](../../modules/network/vpc-peering)).
- Four t4g.nano test hosts and one EC2 Instance Connect Endpoint per VPC ([`testing/probe-hosts`](../../modules/testing/probe-hosts)). No public IP, no NAT, no bastion.

## Cost

| Item | Cost (eu-west-3, Dec 2026) |
| --- | --- |
| 4 × t4g.nano for the whole run (about 15 minutes) | under one cent |
| Peering connections, Instance Connect Endpoints | no charge |
| Data over peering | pings only, a few KB: effectively free |

Measured on 29 Dec 2026: 15 minutes from the first apply to the destroy, about 0.95 instance-hours. Set an AWS Budget alert on the account anyway.

## Run it

```bash
cp terraform.tfvars.example terraform.tfvars   # set lab_tags; change vpc_cidrs if these ranges collide with yours
terraform init
terraform apply
./measure.sh baseline                          # same-AZ and cross-AZ latency, 200 pings each
```

The hosts answer through the Instance Connect Endpoint a minute or two after the apply.

## The experiments (one at a time, apply, then measure)

| # | Change in `terraform.tfvars` | What to record |
| --- | --- | --- |
| 1 | nothing (baseline) | same-AZ vs cross-AZ ping (avg, mdev) |
| 2 | `create_return_routes = false` | ping app → shared; the missing route in shared's route table |
| 3 | `create_return_routes = true`, `transitive_attempt = true` | does `apply` accept the routes? ping app → data |
| 4 | `transitive_attempt = false` (apply), then `direct_app_data = true` (apply) | ping app → data; number of peering connections |
| 5 | `overlap_demo = true` | `terraform plan` only: the exact error |

Experiment 4 takes two applies because both settings write a route to data's CIDR in app's route table: turn the transitive routes off first, or the new route can collide with the old one.

Raw output lands in `results/` (git-ignored). The measured numbers are in [results.md](results.md).

## Clean up

```bash
terraform destroy
```

## Tests

```bash
terraform init -backend=false && terraform test   # plan-only, mocked provider, no AWS calls
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.6.0 |
| aws | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | ~> 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| hosts | ../../modules/testing/probe-hosts | n/a |
| peering | ../../modules/network/vpc-peering | n/a |
| vpc | ../../modules/network/vpc | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_route.transitive_app_to_data](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route.transitive_data_to_app](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| lab\_tags | Tags that identify the lab and when it can be deleted. Applied to every resource through the provider's default\_tags. | <pre>object({<br/>    owner        = string<br/>    delete_after = string<br/>  })</pre> | n/a | yes |
| create\_return\_routes | Experiment 2: set to false to drop the return routes in the shared VPC | `bool` | `true` | no |
| create\_test\_hosts | Create the EC2 test hosts and Instance Connect Endpoints. Set to false on LocalStack. | `bool` | `true` | no |
| direct\_app\_data | Experiment 4: create a direct app <-> data peering connection | `bool` | `false` | no |
| extra\_tags | Extra tags required by your account (set them in terraform.tfvars, not in code) | `map(string)` | `{}` | no |
| overlap\_demo | Experiment 5: add a peering with an overlapping CIDR (plan must fail) | `bool` | `false` | no |
| region | AWS Region for the lab | `string` | `"eu-west-3"` | no |
| transitive\_attempt | Experiment 3: route app <-> data through the shared VPC's peering connections | `bool` | `false` | no |
| vpc\_cidrs | One /16 per VPC. Subnets and host addresses are derived from it, so the defaults reproduce the article's addresses. | <pre>object({<br/>    app    = string<br/>    shared = string<br/>    data   = string<br/>  })</pre> | <pre>{<br/>  "app": "10.10.0.0/16",<br/>  "data": "10.30.0.0/16",<br/>  "shared": "10.20.0.0/16"<br/>}</pre> | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| hosts | Test hosts by VPC |
| peerings | Peering connections and the routes on each side |
| vpcs | VPCs and their CIDRs |
<!-- END_TF_DOCS -->
