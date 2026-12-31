#########################################
# outputs.tf
#########################################

output "vpc" {
  description = "{ id, name, cidr_block }"
  value       = module.vpc.vpc
}

output "subnets" {
  description = "Keyed by {type}-{az}: { id, cidr_block, az }"
  value       = module.vpc.subnets
}

output "route_table_ids" {
  description = "Route table ids keyed by public, transit and private-{az}"
  value       = module.vpc.route_table_ids
}

output "nat_routes" {
  description = "Private AZ => AZ of the NAT gateway its default route uses"
  value       = module.vpc.nat_routes
}
