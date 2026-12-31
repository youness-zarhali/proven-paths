#########################################
# Experiment net-02: one NAT gateway or one per AZ
#########################################

module "plan" {
  source = "../../modules/network/ip-plan"

  base_cidr   = var.vpc_cidr
  vpc_newbits = 0
  vpcs        = { app = 0 }
  azs         = var.azs
}

module "vpc" {
  source = "../../modules/network/vpc"

  vpc_configuration = {
    name             = "net02-app"
    cidr_block       = var.vpc_cidr
    internet_gateway = true
    nat_layout       = var.nat_layout
    nat_failed_azs   = var.failed_azs
  }
  subnets = [for s in module.plan.subnets["app"] : s if s.type != "transit"]
}

module "hosts" {
  source = "../../modules/testing/probe-hosts"

  vpc_name       = "net02-app"
  vpc_id         = module.vpc.vpc.id
  vpc_cidr       = var.vpc_cidr
  eice_subnet_id = module.vpc.subnets["private-${var.azs[0]}"].id
  lab_cidrs      = [var.vpc_cidr]

  hosts = [
    for s in module.plan.subnets["app"] : {
      name       = "app-${substr(s.az, -1, 1)}"
      subnet_id  = module.vpc.subnets["private-${s.az}"].id
      private_ip = cidrhost(s.cidr_block, 10)
      user_data  = file("${path.module}/egress-check/user-data.sh")
    } if s.type == "private"
  ]
}
