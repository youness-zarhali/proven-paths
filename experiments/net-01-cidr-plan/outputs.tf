#########################################
# outputs.tf
#########################################

output "vpc_cidrs" {
  description = "Environment => VPC name => CIDR"
  value       = { for env, p in module.plan : env => p.vpc_cidrs }
}

output "subnets" {
  description = "Environment => VPC name => subnets"
  value       = { for env, p in module.plan : env => p.subnets }
}

output "vpc_overlaps" {
  description = "Pairs of VPCs whose CIDRs overlap anywhere in the plan (should be empty)"
  value       = local.vpc_overlaps
}

output "whole_plan" {
  description = "Subnets, reserved and usable addresses for every environment and VPC"
  value = {
    subnets  = sum([for p in module.plan : p.summary.subnets])
    reserved = sum([for p in module.plan : p.summary.reserved])
    usable   = sum([for p in module.plan : p.summary.usable])
  }
}

output "layouts" {
  description = "Published layout vs one VPC of the new plan"
  value = {
    for k, l in local.layouts : k => {
      cidr_block = l.cidr_block
      subnets    = length(l.subnets)
      reserved   = 5 * length(l.subnets)
      usable     = sum([for s in l.subnets : pow(2, 32 - tonumber(split("/", s.cidr_block)[1])) - 5])
    }
  }
}

output "deployed" {
  description = "The deployed VPC and its subnets"
  value       = { for k, m in module.vpc : k => { vpc = m.vpc, subnets = m.subnets } }
}
