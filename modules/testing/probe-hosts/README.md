# testing/probe-hosts

Tiny private test instances for measurements, reachable through an EC2 Instance Connect Endpoint: no public IP, no bastion, no SSH key left behind.

## Usage

```hcl
module "hosts" {
  source = "../../modules/testing/probe-hosts"

  vpc_name       = "app"
  vpc_id         = module.vpc.vpc.id
  vpc_cidr       = module.vpc.vpc.cidr_block
  eice_subnet_id = module.vpc.subnets["private-eu-west-3a"].id
  lab_cidrs      = ["10.10.0.0/16", "10.20.0.0/16"]

  hosts = [
    { name = "app-a", subnet_id = module.vpc.subnets["private-eu-west-3a"].id, private_ip = "10.10.1.10" },
  ]
}
```

Connect with [`tools/measure/run-on.sh`](../../../tools/measure/run-on.sh), which pushes a temporary key (valid 60 s) with `aws ec2-instance-connect send-ssh-public-key` and tunnels SSH through `aws ec2-instance-connect open-tunnel`.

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
| [aws_ec2_instance_connect_endpoint.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_instance_connect_endpoint) | resource |
| [aws_instance.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) | resource |
| [aws_security_group.eice](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_security_group.host](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| eice\_subnet\_id | Subnet for the EC2 Instance Connect Endpoint | `string` | n/a | yes |
| hosts | Test hosts to create. security\_group\_ids are added to the module's own group (SSH from the endpoint, ICMP from lab\_cidrs). | <pre>list(object({<br/>    name               = string<br/>    subnet_id          = string<br/>    private_ip         = optional(string)<br/>    user_data          = optional(string)<br/>    security_group_ids = optional(list(string), [])<br/>  }))</pre> | n/a | yes |
| lab\_cidrs | CIDRs allowed to ping the hosts | `list(string)` | n/a | yes |
| vpc\_cidr | CIDR of the VPC (the endpoint can only SSH inside it) | `string` | n/a | yes |
| vpc\_id | VPC where the hosts live | `string` | n/a | yes |
| vpc\_name | Name of the VPC, used as a prefix | `string` | n/a | yes |
| default\_tags | Tags applied to every resource | `map(string)` | `{}` | no |
| instance\_type | Instance type for the test hosts (Amazon Linux 2023, arm64) | `string` | `"t4g.nano"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| eice\_id | EC2 Instance Connect Endpoint id |
| hosts | Per host: id, private\_ip, az |
<!-- END_TF_DOCS -->

## Cost

t4g.nano costs about $0.0047 per hour in eu-west-3 (Dec 2026). Instance Connect Endpoints have no charge. Destroy the hosts the same day.
