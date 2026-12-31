# network/vpc

A VPC with public, private and transit subnets, an optional internet gateway and a NAT layout you choose per environment.

- One route table for public subnets, one for transit subnets, and **one per AZ for private subnets**, so each AZ can use its own NAT gateway.
- `nat_layout`: `none`, `single` (one zonal NAT gateway in the first public AZ), `per_az` (one per AZ) or `regional` (one VPC-level NAT gateway in auto mode).
- `nat_failed_azs`: a failure drill. Routes that go through a NAT gateway in those AZs are removed, as if the AZ were lost ([net-02](../../../experiments/net-02-nat-layout)).
- Subnets never map public IPs on launch; giving an instance a public IP is the instance's decision.

Decisions: [ADR 0001](../../../docs/adr/0001-cidr-plan.md) (subnet sizes), [ADR 0002](../../../docs/adr/0002-nat-layout-per-environment.md) (NAT layout).

## Usage

```hcl
module "plan" {
  source      = "../../modules/network/ip-plan"
  base_cidr   = "10.0.0.0/16"
  vpc_newbits = 0
  vpcs        = { app = 0 }
  azs         = ["eu-west-3a", "eu-west-3b"]
}

module "vpc" {
  source = "../../modules/network/vpc"

  vpc_configuration = {
    name             = "app"
    cidr_block       = "10.0.0.0/16"
    internet_gateway = true
    nat_layout       = "per_az"
  }
  subnets = module.plan.subnets["app"]
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.6.0 |
| aws | >= 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| aws | >= 6.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_default_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group) | resource |
| [aws_eip.nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_nat_gateway.regional](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway) | resource |
| [aws_nat_gateway.zonal](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/nat_gateway) | resource |
| [aws_route.private_nat](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route.public_internet](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route_table.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_subnet.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| subnets | Subnets to create: type is public, private or transit, one subnet per type and AZ | <pre>list(object({<br/>    type       = string<br/>    az         = string<br/>    cidr_block = string<br/>  }))</pre> | n/a | yes |
| vpc\_configuration | VPC settings: name, CIDR, DNS, internet gateway and NAT layout (none, single, per\_az or regional). A NAT gateway needs internet\_gateway = true; per\_az needs a public subnet in every private AZ. nat\_failed\_azs simulates an AZ failure in experiments. | <pre>object({<br/>    name                 = string<br/>    cidr_block           = string<br/>    enable_dns_support   = optional(bool, true)<br/>    enable_dns_hostnames = optional(bool, true)<br/>    internet_gateway     = optional(bool, false)<br/>    nat_layout           = optional(string, "none")<br/>    # Failure drill: routes through a NAT gateway in these AZs are removed, as if the AZ were lost.<br/>    nat_failed_azs = optional(list(string), [])<br/>  })</pre> | n/a | yes |
| default\_tags | Tags applied to every resource | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| nat\_gateways | NAT gateways keyed by AZ, or "regional" |
| nat\_routes | Private AZ => AZ of the NAT gateway its default route uses (known at plan time) |
| route\_table\_ids | Route table ids keyed by public, transit and private-{az} |
| subnets | Keyed by {type}-{az}: { id, cidr\_block, az } |
| vpc | { id, name, cidr\_block } |
<!-- END_TF_DOCS -->

## Tests

`terraform init -backend=false && terraform test`: route tables per AZ, each NAT layout, the failure drill, and the preconditions.

## Cost

VPC, subnets, route tables and internet gateway: free. NAT gateways: $0.05 per hour and per GB processed in eu-west-3 (Dec 2026); a regional NAT gateway is billed for each AZ it serves, plus $0.005 per hour for each public IPv4 address.
