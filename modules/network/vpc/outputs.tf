#########################################
# outputs.tf
#########################################

output "vpc" {
  description = "{ id, name, cidr_block }"
  value = {
    id         = aws_vpc.this.id
    name       = local.name
    cidr_block = aws_vpc.this.cidr_block
  }
}

output "subnets" {
  description = "Keyed by {type}-{az}: { id, cidr_block, az }"
  value = {
    for k, s in aws_subnet.this : k => {
      id         = s.id
      cidr_block = s.cidr_block
      az         = s.availability_zone
    }
  }
}

output "route_table_ids" {
  description = "Route table ids keyed by public, transit and private-{az}"
  value       = { for k, rt in aws_route_table.this : k => rt.id }
}

output "nat_routes" {
  description = "Private AZ => AZ of the NAT gateway its default route uses (known at plan time)"
  value       = local.nat_routes
}

output "nat_gateways" {
  description = "NAT gateways keyed by AZ, or \"regional\""
  value = merge(
    { for az, n in aws_nat_gateway.zonal : az => n.id },
    { for n in aws_nat_gateway.regional : "regional" => n.id },
  )
}
