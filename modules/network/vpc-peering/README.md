# network/vpc-peering

Same-account, same-Region VPC peering connections, **with the routes on both sides** and a plan-time check that refuses overlapping CIDRs.

## Why this module exists

The two most common peering failures are silent: a missing return route, and a "transitive" route through a third VPC. AWS accepts both, shows everything `active`, and drops the packets ([net-04](../../../experiments/net-04-peering-transitivity)). This module makes the routes part of the connection, so forgetting one has to be done on purpose, and it fails at `terraform plan` on overlapping CIDRs instead of leaving a connection in the `failed` state.

Decision: [ADR 0004](../../../docs/adr/0004-vpc-peering-below-n-vpcs.md), peering below a small, stable number of VPCs.

## Usage

```hcl
module "peering" {
  source = "../../modules/network/vpc-peering"

  peerings = [
    {
      name = "app-shared"
      requester = {
        vpc_id          = module.vpc["app"].vpc.id
        cidr_block      = module.vpc["app"].vpc.cidr_block
        route_table_ids = values(module.vpc["app"].route_table_ids)
      }
      accepter = {
        vpc_id          = module.vpc["shared"].vpc.id
        cidr_block      = module.vpc["shared"].vpc.cidr_block
        route_table_ids = values(module.vpc["shared"].route_table_ids)
      }
    },
  ]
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
| [aws_route.accepter](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_route.requester](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route) | resource |
| [aws_vpc_peering_connection.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_peering_connection) | resource |
| [aws_vpc_peering_connection_options.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_peering_connection_options) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| peerings | Peering connections to create, with the route tables to update on each side. Validated: unique names, no overlapping CIDRs. Set create\_requester\_routes or create\_accepter\_routes to false only to reproduce a missing route. | <pre>list(object({<br/>    name = string<br/><br/>    requester = object({<br/>      vpc_id          = string<br/>      cidr_block      = string<br/>      route_table_ids = list(string)<br/>    })<br/><br/>    accepter = object({<br/>      vpc_id          = string<br/>      cidr_block      = string<br/>      route_table_ids = list(string)<br/>    })<br/><br/>    allow_remote_vpc_dns_resolution = optional(bool, true)<br/><br/>    # Set one of these to false to reproduce the "forgot the return route" failure.<br/>    create_requester_routes = optional(bool, true)<br/>    create_accepter_routes  = optional(bool, true)<br/>  }))</pre> | n/a | yes |
| default\_tags | Tags applied to every resource | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| peerings | Per connection: id, status, routes\_out and routes\_return |
| routes | Per connection: destination CIDRs of the requester and accepter routes (known at plan time, used by the tests) |
<!-- END_TF_DOCS -->

## Limits

- Same account and same Region only (`auto_accept = true`). Cross-account or cross-Region peering needs `aws_vpc_peering_connection_accepter` with a second provider.
- One route per route table and connection; it doesn't handle secondary CIDR blocks yet.

## Tests

```bash
terraform init -backend=false && terraform test   # plan-only, mocked provider, no AWS calls
```

## Cost

Peering connections have no hourly charge. Data within one AZ is free; data across AZs pays the standard inter-AZ rate in each direction.
