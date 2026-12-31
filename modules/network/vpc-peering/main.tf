#########################################
# main.tf
#########################################
# Same-account, same-Region peering (auto_accept). For cross-account or
# cross-Region peering, the accepter side needs aws_vpc_peering_connection_accepter
# with a second provider: see "What changes at scale" in the article.

locals {
  peerings = { for p in var.peerings : p.name => p }

  ####### Requester side: route to the accepter CIDR #######
  requester_routes = {
    for r in flatten([
      for p in var.peerings : [
        for i, rt in p.requester.route_table_ids : {
          key            = "${p.name}-requester-${i}"
          peering        = p.name
          route_table_id = rt
          destination    = p.accepter.cidr_block
        }
      ] if p.create_requester_routes
    ]) : r.key => r
  }

  ####### Accepter side: the return route people forget #######
  accepter_routes = {
    for r in flatten([
      for p in var.peerings : [
        for i, rt in p.accepter.route_table_ids : {
          key            = "${p.name}-accepter-${i}"
          peering        = p.name
          route_table_id = rt
          destination    = p.requester.cidr_block
        }
      ] if p.create_accepter_routes
    ]) : r.key => r
  }
}

####### Peering connection #######

resource "aws_vpc_peering_connection" "this" {
  for_each = local.peerings

  vpc_id      = each.value.requester.vpc_id
  peer_vpc_id = each.value.accepter.vpc_id
  auto_accept = true

  tags = merge(var.default_tags, {
    Name = each.key
  })
}

####### DNS resolution across the peering #######

resource "aws_vpc_peering_connection_options" "this" {
  for_each = { for k, p in local.peerings : k => p if p.allow_remote_vpc_dns_resolution }

  vpc_peering_connection_id = aws_vpc_peering_connection.this[each.key].id

  requester {
    allow_remote_vpc_dns_resolution = true
  }

  accepter {
    allow_remote_vpc_dns_resolution = true
  }
}

####### Routes on both sides #######

resource "aws_route" "requester" {
  for_each = local.requester_routes

  route_table_id            = each.value.route_table_id
  destination_cidr_block    = each.value.destination
  vpc_peering_connection_id = aws_vpc_peering_connection.this[each.value.peering].id
}

resource "aws_route" "accepter" {
  for_each = local.accepter_routes

  route_table_id            = each.value.route_table_id
  destination_cidr_block    = each.value.destination
  vpc_peering_connection_id = aws_vpc_peering_connection.this[each.value.peering].id
}
