#########################################
# Private subnet NACL: default, published (broken) or fixed
#########################################

locals {
  # Lab access only: the Instance Connect Endpoint sits in the public subnet.
  ssh_from_endpoint = { rule_number = 90, action = "allow", from_port = 22, to_port = 22, cidr = local.subnets["public"].cidr_block }

  private_inbound = {
    # The first version: replies allowed only from inside the VPC, so replies through the NAT gateway are dropped.
    published = [local.ssh_from_endpoint, { rule_number = 100, action = "allow", from_port = 1024, to_port = 65535, cidr = var.vpc_cidr }]
    # Replies through a NAT gateway keep the internet server's address.
    fixed = [local.ssh_from_endpoint, { rule_number = 100, action = "allow", from_port = 1024, to_port = 65535, cidr = "0.0.0.0/0" }]
  }
}

resource "aws_network_acl" "private" {
  #checkov:skip=CKV2_AWS_1:Attached through subnet_ids
  count = var.nacl_version == "default" ? 0 : 1

  vpc_id     = module.vpc.vpc.id
  subnet_ids = [module.vpc.subnets["private-${var.az}"].id]

  tags = { Name = "net03-private-${var.nacl_version}" }
}

resource "aws_network_acl_rule" "private_in" {
  for_each = { for r in lookup(local.private_inbound, var.nacl_version, []) : r.rule_number => r }

  network_acl_id = aws_network_acl.private[0].id
  egress         = false
  rule_number    = each.value.rule_number
  rule_action    = each.value.action
  protocol       = "tcp"
  from_port      = each.value.from_port
  to_port        = each.value.to_port
  cidr_block     = each.value.cidr
}

resource "aws_network_acl_rule" "private_out" {
  count = var.nacl_version == "default" ? 0 : 1

  network_acl_id = aws_network_acl.private[0].id
  egress         = true
  rule_number    = 100
  rule_action    = "allow"
  protocol       = "-1"
  cidr_block     = "0.0.0.0/0"
}
