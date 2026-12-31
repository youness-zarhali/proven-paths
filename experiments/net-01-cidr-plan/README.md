# net-01: plan CIDRs so they never overlap

**Question:** how big should a VPC be, and how do you plan CIDRs so two VPCs can never collide?

Article: *The CIDR You Pick on Day One Decides What This VPC Can Ever Connect To* (AWS Networking, Measured, part 1, revised). Decision: [ADR 0001](../../docs/adr/0001-cidr-plan.md).

![IP plan](diagram.png)

## What it does

- Computes the whole plan with [`network/ip-plan`](../../modules/network/ip-plan): one /12 per environment, one /16 per VPC at an index, then a /24 public, /28 transit and /20 private subnet per AZ.
- Optionally deploys, side by side:
  - `published`: the first version's VPC, /21 public and private subnets in 3 AZs;
  - `plan`: one VPC of the new plan (prod `app` by default), 2 AZs.
- `overlap_demo = true` creates two VPCs with the same CIDR and requests a peering between them, with plain resources so AWS (not the module) has to refuse it.

## Cost

Free: VPCs, subnets, route tables and a failed peering request. Measured run: 48 seconds from apply to destroy.

## Run it

```bash
terraform init
terraform test                 # the plan's math, no AWS calls
terraform plan                 # outputs: vpc_cidrs, subnets, whole_plan, layouts, vpc_overlaps

# deploy both layouts and the overlap demo in terraform.tfvars:
#   layouts = ["published", "plan"]
#   overlap_demo = true
terraform apply                # the peering request fails on purpose
aws ec2 describe-subnets --filters Name=vpc-id,Values=<vpc-id> \
  --query 'Subnets[].[CidrBlock,AvailableIpAddressCount]'
terraform destroy
```

All four VPCs at once use the default VPC quota of eu-west-3 (5, with the default VPC).

Results: [results.md](results.md).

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
| plan | ../../modules/network/ip-plan | n/a |
| vpc | ../../modules/network/vpc | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_vpc.overlap](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |
| [aws_vpc_peering_connection.overlap](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_peering_connection) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| lab\_tags | Tags that identify the lab and when it can be deleted. Applied to every resource through the provider's default\_tags. | <pre>object({<br/>    owner        = string<br/>    delete_after = string<br/>  })</pre> | n/a | yes |
| azs | AZs of the new plan | `list(string)` | <pre>[<br/>  "eu-west-3a",<br/>  "eu-west-3b"<br/>]</pre> | no |
| env\_blocks | One block per environment; every VPC is carved from its environment's block | `map(string)` | <pre>{<br/>  "nonprod": "10.16.0.0/12",<br/>  "prod": "10.0.0.0/12",<br/>  "shared": "10.32.0.0/12"<br/>}</pre> | no |
| extra\_tags | Extra tags required by your account (set them in terraform.tfvars, not in code) | `map(string)` | `{}` | no |
| layouts | VPCs to deploy: published (the first version's /21 layout) and/or plan (one VPC of the new plan) | `set(string)` | `[]` | no |
| overlap\_cidr | The CIDR both teams picked | `string` | `"10.0.0.0/16"` | no |
| overlap\_demo | Create two VPCs with the same CIDR and request a peering between them | `bool` | `false` | no |
| plan\_vpc | Which VPC of the plan to deploy with layouts = ["plan"] | <pre>object({<br/>    env  = optional(string, "prod")<br/>    name = optional(string, "app")<br/>  })</pre> | `{}` | no |
| published | The first version's layout: /21 public and private subnets in each AZ | <pre>object({<br/>    cidr_block = optional(string, "10.0.0.0/16")<br/>    azs        = optional(list(string), ["eu-west-3a", "eu-west-3b", "eu-west-3c"])<br/>  })</pre> | `{}` | no |
| region | AWS Region for the lab | `string` | `"eu-west-3"` | no |
| vpcs | VPC name => index inside its environment block (0-15 for /16 VPCs in a /12) | `map(number)` | <pre>{<br/>  "app": 0,<br/>  "data": 1,<br/>  "shared": 2<br/>}</pre> | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| deployed | The deployed VPC and its subnets |
| layouts | Published layout vs one VPC of the new plan |
| subnets | Environment => VPC name => subnets |
| vpc\_cidrs | Environment => VPC name => CIDR |
| vpc\_overlaps | Pairs of VPCs whose CIDRs overlap anywhere in the plan (should be empty) |
| whole\_plan | Subnets, reserved and usable addresses for every environment and VPC |
<!-- END_TF_DOCS -->
