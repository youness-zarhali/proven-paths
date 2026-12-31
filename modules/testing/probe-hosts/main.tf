#########################################
# main.tf
#########################################
# Tiny private test instances, reachable through an EC2 Instance Connect
# Endpoint: no public IP, no bastion, no SSH key left behind.

data "aws_ssm_parameter" "al2023_arm64" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

####### Security groups #######

resource "aws_security_group" "eice" {
  name        = "${var.vpc_name}-eice"
  description = "EC2 Instance Connect Endpoint"
  vpc_id      = var.vpc_id

  egress {
    description = "SSH to the test hosts in this VPC"
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = [var.vpc_cidr]
  }

  tags = merge(var.default_tags, { Name = "${var.vpc_name}-eice" })
}

resource "aws_security_group" "host" {
  #checkov:skip=CKV_AWS_382:Test hosts must reach the external endpoints they measure
  name        = "${var.vpc_name}-test-host"
  description = "Lab test hosts"
  vpc_id      = var.vpc_id

  ingress {
    description     = "SSH from the Instance Connect Endpoint"
    protocol        = "tcp"
    from_port       = 22
    to_port         = 22
    security_groups = [aws_security_group.eice.id]
  }

  ingress {
    description = "ICMP from the lab ranges (ping)"
    protocol    = "icmp"
    from_port   = -1
    to_port     = -1
    cidr_blocks = var.lab_cidrs
  }

  egress {
    description = "All outbound"
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.default_tags, { Name = "${var.vpc_name}-test-host" })
}

####### Instance Connect Endpoint (free) #######

resource "aws_ec2_instance_connect_endpoint" "this" {
  subnet_id          = var.eice_subnet_id
  security_group_ids = [aws_security_group.eice.id]
  preserve_client_ip = false

  tags = merge(var.default_tags, { Name = "${var.vpc_name}-eice" })
}

####### Test hosts #######

resource "aws_instance" "this" {
  #checkov:skip=CKV_AWS_126:Test hosts live for minutes; detailed monitoring is billed
  #checkov:skip=CKV2_AWS_41:Test hosts call no AWS API, so no IAM role is the least privilege
  for_each = { for h in var.hosts : h.name => h }

  ami                    = data.aws_ssm_parameter.al2023_arm64.value
  instance_type          = var.instance_type
  subnet_id              = each.value.subnet_id
  private_ip             = each.value.private_ip
  vpc_security_group_ids = concat([aws_security_group.host.id], each.value.security_group_ids)
  user_data              = each.value.user_data

  associate_public_ip_address = false
  ebs_optimized               = true

  root_block_device {
    encrypted = true
  }

  metadata_options {
    http_tokens = "required"
  }

  tags = merge(var.default_tags, { Name = each.key })
}
