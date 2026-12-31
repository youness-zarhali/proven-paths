#########################################
# outputs.tf
#########################################

output "vpc_cidrs" {
  description = "VPC name => CIDR"
  value       = local.vpc_cidrs
}

output "subnets" {
  description = "VPC name => list of { type, az, cidr_block }, the shape network/vpc expects"
  value       = local.subnets
}

output "summary" {
  description = "Subnet count, addresses AWS reserves (5 per subnet) and usable addresses, for the whole plan"
  value = {
    subnets  = length(local.all_subnets)
    reserved = 5 * length(local.all_subnets)
    usable   = sum([for s in local.all_subnets : pow(2, 32 - tonumber(split("/", s.cidr_block)[1])) - 5])
  }
}
