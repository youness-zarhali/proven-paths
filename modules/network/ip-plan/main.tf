#########################################
# main.tf
#########################################
# Inside each VPC (sizes for a /16):
#   first /20   public /24s (one per AZ), then one /24 split into transit /28s
#   next /20s   one private /20 per AZ

locals {
  vpc_cidrs = { for name, i in var.vpcs : name => cidrsubnet(var.base_cidr, var.vpc_newbits, i) }

  subnets = {
    for name, cidr in local.vpc_cidrs : name => concat(
      [for i, az in var.azs : { type = "public", az = az, cidr_block = cidrsubnet(cidr, 8, i) }],
      [for i, az in var.azs : { type = "transit", az = az, cidr_block = cidrsubnet(cidrsubnet(cidr, 8, length(var.azs)), 4, i) }],
      [for i, az in var.azs : { type = "private", az = az, cidr_block = cidrsubnet(cidr, 4, i + 1) }],
    )
  }

  all_subnets = flatten(values(local.subnets))
}
