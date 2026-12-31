#########################################
# app-a (private) and alb-a (public, stands in for the load balancer)
#########################################

module "hosts" {
  source = "../../modules/testing/probe-hosts"

  vpc_name       = "net03-app"
  vpc_id         = module.vpc.vpc.id
  vpc_cidr       = var.vpc_cidr
  eice_subnet_id = module.vpc.subnets["public-${var.az}"].id
  lab_cidrs      = [var.vpc_cidr]

  hosts = [
    {
      name               = "app-a"
      subnet_id          = module.vpc.subnets["private-${var.az}"].id
      private_ip         = cidrhost(local.subnets["private"].cidr_block, 10)
      security_group_ids = [module.security_groups.ids["app"]]
      user_data          = file("${path.module}/checks/listener.sh")
    },
    {
      name               = "alb-a"
      subnet_id          = module.vpc.subnets["public-${var.az}"].id
      private_ip         = cidrhost(local.subnets["public"].cidr_block, 10)
      security_group_ids = [module.security_groups.ids["alb"]]
    },
  ]
}
