# compositions/standard-vpc

The platform's standard VPC, from the IP plan in one call: [`network/ip-plan`](../../network/ip-plan) turns the environment block and the VPC's index into CIDRs, [`network/vpc`](../../network/vpc) builds them. It's the module the Terragrunt `standard-vpc` unit deploys. The name says what it guarantees, not a topology: a Transit Gateway attachment would become an input, not another module.

Building blocks stay generic; compositions like this one carry the platform's opinions (the subnet layout of [ADR 0001](../../../docs/adr/0001-cidr-plan.md)).

## Usage

```hcl
module "vpc_data" {
  source = "../../modules/compositions/standard-vpc"

  name      = "data"
  env_block = "10.0.0.0/12"
  vpcs      = { app = 0, data = 1 }   # the whole environment, so duplicate indexes fail here too
  azs       = ["eu-west-3a", "eu-west-3b"]
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.9.0 |
| aws | >= 6.0 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| plan | ../../network/ip-plan | n/a |
| vpc | ../../network/vpc | n/a |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| azs | AZs for the subnets | `list(string)` | n/a | yes |
| env\_block | The environment's block from the IP plan, e.g. 10.0.0.0/12 | `string` | n/a | yes |
| name | Name of this VPC; must be a key of vpcs | `string` | n/a | yes |
| vpcs | Every VPC of the environment => index. Passed whole so a duplicate index fails here too. | `map(number)` | n/a | yes |
| default\_tags | Tags applied to every resource | `map(string)` | `{}` | no |
| internet\_gateway | Attach an internet gateway | `bool` | `false` | no |
| nat\_layout | none, single, per\_az or regional (needs internet\_gateway) | `string` | `"none"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| nat\_routes | Private AZ => AZ of the NAT gateway its default route uses |
| route\_table\_ids | Route table ids keyed by public, transit and private-{az} |
| subnets | Keyed by {type}-{az}: { id, cidr\_block, az } |
| vpc | { id, name, cidr\_block } |
<!-- END_TF_DOCS -->

## Cost

Free with `nat_layout = "none"`. NAT gateways are billed: see `network/vpc`.
