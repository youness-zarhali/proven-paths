# network/ip-plan

Derives every VPC and subnet CIDR from one block and an index per VPC. No provider, no resources: it's arithmetic you can test.

Decision: [ADR 0001](../../../docs/adr/0001-cidr-plan.md).

```
base_cidr (e.g. 10.0.0.0/12, one per environment)
└── VPC /16 at index i            cidrsubnet(base_cidr, 4, i)
    ├── first /20: public /24 per AZ, then one /24 split into transit /28s
    └── next /20s: one private /20 per AZ
```

With 2 AZs, the prod `app` VPC (index 0 of 10.0.0.0/12) gets public 10.0.0.0/24 and 10.0.1.0/24, transit 10.0.2.0/28 and 10.0.2.16/28, private 10.0.16.0/20 and 10.0.32.0/20.

## Usage

```hcl
module "plan" {
  source   = "../../modules/network/ip-plan"
  for_each = { prod = "10.0.0.0/12", nonprod = "10.16.0.0/12" }

  base_cidr = each.value
  vpcs      = { app = 0, data = 1, shared = 2 }
  azs       = ["eu-west-3a", "eu-west-3b"]
}

# module.plan["prod"].subnets["app"] feeds network/vpc directly.
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| terraform | >= 1.6.0 |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| azs | 1 to 14 Availability Zones; each gets a public /24, a transit /28 and a private /20 per VPC | `list(string)` | n/a | yes |
| base\_cidr | Block the VPCs are carved from, usually one per environment (e.g. 10.0.0.0/12) | `string` | n/a | yes |
| vpcs | VPC name => index inside base\_cidr. Two VPCs with the same index fail at plan time. | `map(number)` | n/a | yes |
| vpc\_newbits | Bits added to base\_cidr for each VPC: 4 turns a /12 into /16 VPCs. 0 uses base\_cidr as the only VPC. | `number` | `4` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| subnets | VPC name => list of { type, az, cidr\_block }, the shape network/vpc expects |
| summary | Subnet count, addresses AWS reserves (5 per subnet) and usable addresses, for the whole plan |
| vpc\_cidrs | VPC name => CIDR |
<!-- END_TF_DOCS -->
