#########################################
# outputs.tf
#########################################

output "peerings" {
  description = "Per connection: id, status, routes_out and routes_return"
  value = {
    for k, pcx in aws_vpc_peering_connection.this : k => {
      id            = pcx.id
      status        = pcx.accept_status
      routes_out    = [for r in aws_route.requester : "${r.route_table_id} ${r.destination_cidr_block}" if r.vpc_peering_connection_id == pcx.id]
      routes_return = [for r in aws_route.accepter : "${r.route_table_id} ${r.destination_cidr_block}" if r.vpc_peering_connection_id == pcx.id]
    }
  }
}

output "routes" {
  description = "Per connection: destination CIDRs of the requester and accepter routes (known at plan time, used by the tests)"
  value = {
    for name in keys(local.peerings) : name => {
      requester = [for k, r in aws_route.requester : r.destination_cidr_block if local.requester_routes[k].peering == name]
      accepter  = [for k, r in aws_route.accepter : r.destination_cidr_block if local.accepter_routes[k].peering == name]
    }
  }
}
