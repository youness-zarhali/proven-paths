# network/security-groups

Security groups that reference each other by name, built with the standalone `aws_vpc_security_group_ingress_rule` / `egress_rule` resources (one resource per rule).

- A rule's peer is another group of the same map (`security_group`) or a CIDR (`cidr_ipv4`), never both.
- Rules are keyed by `<group>/<description>`: two rules on the same ports from different sources can't collide, and reordering rules doesn't recreate them.
- Plan-time checks: exactly one peer per rule, references to groups that exist, unique descriptions per group and direction.

Decision: [ADR 0003](../../../docs/adr/0003-security-groups-by-reference.md).

## Usage

```hcl
module "security_groups" {
  source = "../../modules/network/security-groups"
  vpc_id = module.vpc.vpc.id

  security_groups = {
    app = {
      description = "App tier"
      ingress     = [{ description = "From the load balancer tier", ip_protocol = "tcp", from_port = 8080, to_port = 8080, security_group = "alb" }]
      egress      = [{ description = "To the database tier", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "db" }]
    }
    db = {
      description = "Database tier"
      ingress     = [{ description = "Postgres from the app tier only", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "app" }]
    }
    alb = { description = "Load balancer tier" }
  }
}
```

Terraform removes the default allow-all egress rule from groups it creates: declare the egress each tier needs.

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
| [aws_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_vpc_security_group_egress_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| security\_groups | Security groups by name. Each rule has a description (unique per group and direction, used as its key), ip\_protocol, from\_port, to\_port and exactly one peer: security\_group (another group of this map) or cidr\_ipv4. | <pre>map(object({<br/>    description = string<br/>    ingress = optional(list(object({<br/>      description    = string<br/>      ip_protocol    = string<br/>      from_port      = optional(number)<br/>      to_port        = optional(number)<br/>      security_group = optional(string)<br/>      cidr_ipv4      = optional(string)<br/>    })), [])<br/>    egress = optional(list(object({<br/>      description    = string<br/>      ip_protocol    = string<br/>      from_port      = optional(number)<br/>      to_port        = optional(number)<br/>      security_group = optional(string)<br/>      cidr_ipv4      = optional(string)<br/>    })), [])<br/>  }))</pre> | n/a | yes |
| vpc\_id | VPC of the security groups | `string` | n/a | yes |
| default\_tags | Tags applied to every resource | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| ids | Security group name => id |
| rules | Group => ingress / egress => rule description => peer (a group name or a CIDR), known at plan time |
<!-- END_TF_DOCS -->

## Cost

Security groups and rules are free. Rules per group and groups per interface have quotas: fewer, broader groups per tier are easier to live with.
