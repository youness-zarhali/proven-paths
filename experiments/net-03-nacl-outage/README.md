# net-03: the NACL that broke outbound calls

**Question:** when are network ACLs worth it, and what should security groups reference?

Article: *A Tightened NACL Broke My Outbound Calls: Security Groups vs NACLs, Revisited* (AWS Networking, Measured, part 3, revised). Decision: [ADR 0003](../../docs/adr/0003-security-groups-by-reference.md).

![The outage](diagram.png)

## What it builds

- The part 2 VPC in one AZ: a public /24 and a private /20, an internet gateway and one NAT gateway.
- Three security groups that reference each other: `alb → app → db` ([`network/security-groups`](../../modules/network/security-groups)).
- `app-a` in the private subnet (security group `app`, an HTTP listener on 8080) and `alb-a` in the public subnet (security group `alb`), standing in for the load balancer. The Instance Connect Endpoint sits in the public subnet.
- The private subnet's NACL, set by `nacl_version`:
  - `default`: the VPC's default NACL;
  - `published`: the first version's bug, inbound TCP 1024–65535 from the VPC range only;
  - `fixed`: inbound TCP 1024–65535 from 0.0.0.0/0.

  Both custom versions add rule 90 (SSH from the public subnet) so the lab stays reachable.

## Cost

One NAT gateway and its public IPv4 address, two t4g.nano. The measured run (27 minutes) cost about $0.03.

## Run it

```bash
terraform init && terraform apply                     # nacl_version = "default"
./checks/outbound.sh                                  # 100 HTTPS calls from app-a, then alb-a -> app-a:8080
terraform apply -var nacl_version=published && ./checks/outbound.sh
terraform apply -var nacl_version=fixed && ./checks/outbound.sh
terraform destroy
```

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
| hosts | ../../modules/testing/probe-hosts | n/a |
| plan | ../../modules/network/ip-plan | n/a |
| security\_groups | ../../modules/network/security-groups | n/a |
| vpc | ../../modules/network/vpc | n/a |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_network_acl.private](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl) | resource |
| [aws_network_acl_rule.private_in](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl_rule) | resource |
| [aws_network_acl_rule.private_out](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| lab\_tags | Tags that identify the lab and when it can be deleted. Applied to every resource through the provider's default\_tags. | <pre>object({<br/>    owner        = string<br/>    delete_after = string<br/>  })</pre> | n/a | yes |
| az | The lab uses one AZ | `string` | `"eu-west-3a"` | no |
| extra\_tags | Extra tags required by your account (set them in terraform.tfvars, not in code) | `map(string)` | `{}` | no |
| nacl\_version | NACL on the private subnet: default (AWS default NACL), published (the first version's bug) or fixed | `string` | `"default"` | no |
| region | AWS Region for the lab | `string` | `"eu-west-3"` | no |
| vpc\_cidr | VPC CIDR; subnets come from the part 1 plan | `string` | `"10.0.0.0/16"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| hosts | app-a and alb-a: id, private IP, AZ |
| private\_nacl\_inbound | Inbound rules of the private subnet's custom NACL (empty with the default NACL) |
| security\_group\_rules | Each rule's peer: a security group name or a CIDR |
<!-- END_TF_DOCS -->
