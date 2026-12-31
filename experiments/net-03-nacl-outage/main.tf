#########################################
# Experiment net-03: the NACL that broke outbound calls
#########################################

module "plan" {
  source = "../../modules/network/ip-plan"

  base_cidr   = var.vpc_cidr
  vpc_newbits = 0
  vpcs        = { app = 0 }
  azs         = [var.az]
}

locals {
  subnets = { for s in module.plan.subnets["app"] : s.type => s if s.type != "transit" }
}

module "vpc" {
  source = "../../modules/network/vpc"

  vpc_configuration = {
    name             = "net03-app"
    cidr_block       = var.vpc_cidr
    internet_gateway = true
    nat_layout       = "single"
  }
  subnets = values(local.subnets)
}
