#########################################
# outputs.tf
#########################################

output "hosts" {
  description = "app-a and app-b: id, private IP, AZ"
  value       = module.hosts.hosts
}

output "nat_routes" {
  description = "Private AZ => AZ of the NAT gateway it uses; a missing AZ has no egress"
  value       = module.vpc.nat_routes
}

output "nat_gateways" {
  description = "NAT gateway ids"
  value       = module.vpc.nat_gateways
}
