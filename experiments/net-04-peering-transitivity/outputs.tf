#########################################
# outputs.tf
#########################################

output "vpcs" {
  description = "VPCs and their CIDRs"
  value       = { for k, v in module.vpc : k => v.vpc }
}

output "peerings" {
  description = "Peering connections and the routes on each side"
  value       = module.peering.peerings
}

output "hosts" {
  description = "Test hosts by VPC"
  value       = { for k, m in module.hosts : k => m.hosts }
}
