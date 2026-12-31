#########################################
# main.tf
#########################################
# A VPC from the IP plan: the plan gives the CIDRs, network/vpc builds them.

module "plan" {
  source = "../../network/ip-plan"

  base_cidr = var.env_block
  vpcs      = var.vpcs
  azs       = var.azs
}

module "vpc" {
  source = "../../network/vpc"

  vpc_configuration = {
    name             = var.name
    cidr_block       = module.plan.vpc_cidrs[var.name]
    internet_gateway = var.internet_gateway
    nat_layout       = var.nat_layout
  }
  subnets      = module.plan.subnets[var.name]
  default_tags = var.default_tags
}
