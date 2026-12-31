#########################################
# main.tf
#########################################

locals {
  rules = {
    for direction in ["ingress", "egress"] : direction => merge([
      for name, g in var.security_groups : {
        for r in g[direction] : "${name}/${r.description}" => merge(r, { group = name })
      }
    ]...)
  }
}

resource "aws_security_group" "this" {
  #checkov:skip=CKV2_AWS_5:Attached by the caller through the ids output
  for_each = var.security_groups

  name        = each.key
  description = each.value.description
  vpc_id      = var.vpc_id

  tags = merge(var.default_tags, { Name = each.key })
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = local.rules.ingress

  security_group_id            = aws_security_group.this[each.value.group].id
  description                  = each.value.description
  ip_protocol                  = each.value.ip_protocol
  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  referenced_security_group_id = each.value.security_group == null ? null : aws_security_group.this[each.value.security_group].id
  cidr_ipv4                    = each.value.cidr_ipv4

  tags = var.default_tags
}

resource "aws_vpc_security_group_egress_rule" "this" {
  for_each = local.rules.egress

  security_group_id            = aws_security_group.this[each.value.group].id
  description                  = each.value.description
  ip_protocol                  = each.value.ip_protocol
  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  referenced_security_group_id = each.value.security_group == null ? null : aws_security_group.this[each.value.security_group].id
  cidr_ipv4                    = each.value.cidr_ipv4

  tags = var.default_tags
}
