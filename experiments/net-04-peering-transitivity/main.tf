#########################################
# Experiment net-04: VPC peering transitivity
#########################################
#
#   app (10.10.0.0/16) <--pcx--> shared (10.20.0.0/16) <--pcx--> data (10.30.0.0/16)
#
# Experiments, switched on with variables (see terraform.tfvars.example):
#   1. Same-AZ vs cross-AZ latency over a peering connection.
#   2. create_return_routes = false   -> the forgotten return route.
#   3. transitive_attempt   = true    -> try to reach data from app through shared.
#   4. direct_app_data      = true    -> the fix: a direct app <-> data peering.
#   5. overlap_demo         = true    -> plan fails on overlapping CIDRs.

locals {
  default_tags = {
    Experiment = "net-04-peering-transitivity"
  }

  # Ping is allowed from the three lab VPCs only.
  lab_cidrs = values(var.vpc_cidrs)

  # Subnets are derived from the VPC CIDRs: .1.0/24 in 3a, shared also .2.0/24 in 3b.
  vpcs = {
    app = {
      cidr_block = var.vpc_cidrs.app
      subnets    = [{ type = "private", az = "eu-west-3a", cidr_block = cidrsubnet(var.vpc_cidrs.app, 8, 1) }]
    }
    shared = {
      cidr_block = var.vpc_cidrs.shared
      subnets = [
        { type = "private", az = "eu-west-3a", cidr_block = cidrsubnet(var.vpc_cidrs.shared, 8, 1) },
        { type = "private", az = "eu-west-3b", cidr_block = cidrsubnet(var.vpc_cidrs.shared, 8, 2) },
      ]
    }
    data = {
      cidr_block = var.vpc_cidrs.data
      subnets    = [{ type = "private", az = "eu-west-3a", cidr_block = cidrsubnet(var.vpc_cidrs.data, 8, 1) }]
    }
  }
}

#########################################
# VPCs
#########################################

module "vpc" {
  source   = "../../modules/network/vpc"
  for_each = local.vpcs

  vpc_configuration = {
    name       = each.key
    cidr_block = each.value.cidr_block
  }

  subnets      = each.value.subnets
  default_tags = local.default_tags
}

#########################################
# Peering connections
#########################################

module "peering" {
  source = "../../modules/network/vpc-peering"

  peerings = concat(
    [
      {
        name = "app-shared"
        requester = {
          vpc_id          = module.vpc["app"].vpc.id
          cidr_block      = module.vpc["app"].vpc.cidr_block
          route_table_ids = values(module.vpc["app"].route_table_ids)
        }
        accepter = {
          vpc_id          = module.vpc["shared"].vpc.id
          cidr_block      = module.vpc["shared"].vpc.cidr_block
          route_table_ids = values(module.vpc["shared"].route_table_ids)
        }
        create_accepter_routes = var.create_return_routes
      },
      {
        name = "shared-data"
        requester = {
          vpc_id          = module.vpc["shared"].vpc.id
          cidr_block      = module.vpc["shared"].vpc.cidr_block
          route_table_ids = values(module.vpc["shared"].route_table_ids)
        }
        accepter = {
          vpc_id          = module.vpc["data"].vpc.id
          cidr_block      = module.vpc["data"].vpc.cidr_block
          route_table_ids = values(module.vpc["data"].route_table_ids)
        }
      },
    ],
    var.direct_app_data ? [
      {
        name = "app-data"
        requester = {
          vpc_id          = module.vpc["app"].vpc.id
          cidr_block      = module.vpc["app"].vpc.cidr_block
          route_table_ids = values(module.vpc["app"].route_table_ids)
        }
        accepter = {
          vpc_id          = module.vpc["data"].vpc.id
          cidr_block      = module.vpc["data"].vpc.cidr_block
          route_table_ids = values(module.vpc["data"].route_table_ids)
        }
      },
    ] : [],
    var.overlap_demo ? [
      {
        # Plan fails here on purpose: the upper half of app's CIDR (10.10.128.0/17
        # with the defaults) sits inside app's own 10.10.0.0/16.
        name = "app-overlap"
        requester = {
          vpc_id          = module.vpc["app"].vpc.id
          cidr_block      = module.vpc["app"].vpc.cidr_block
          route_table_ids = []
        }
        accepter = {
          vpc_id          = module.vpc["shared"].vpc.id
          cidr_block      = cidrsubnet(var.vpc_cidrs.app, 1, 1)
          route_table_ids = []
        }
      },
    ] : [],
  )

  default_tags = local.default_tags
}

#########################################
# Experiment 3: the transitive "shortcut"
#########################################
# AWS accepts these routes. The question for the lab is what happens to the packets.

resource "aws_route" "transitive_app_to_data" {
  count = var.transitive_attempt ? 1 : 0

  route_table_id            = module.vpc["app"].route_table_ids["private-eu-west-3a"]
  destination_cidr_block    = module.vpc["data"].vpc.cidr_block
  vpc_peering_connection_id = module.peering.peerings["app-shared"].id

  lifecycle {
    precondition {
      condition     = !var.direct_app_data
      error_message = "transitive_attempt and direct_app_data both create a route to data in the app route table. Enable only one."
    }
  }
}

resource "aws_route" "transitive_data_to_app" {
  count = var.transitive_attempt ? 1 : 0

  route_table_id            = module.vpc["data"].route_table_ids["private-eu-west-3a"]
  destination_cidr_block    = module.vpc["app"].vpc.cidr_block
  vpc_peering_connection_id = module.peering.peerings["shared-data"].id
}

#########################################
# Test hosts (skip on LocalStack)
#########################################

module "hosts" {
  source   = "../../modules/testing/probe-hosts"
  for_each = var.create_test_hosts ? local.vpcs : {}

  vpc_name       = each.key
  vpc_id         = module.vpc[each.key].vpc.id
  vpc_cidr       = module.vpc[each.key].vpc.cidr_block
  eice_subnet_id = module.vpc[each.key].subnets["private-eu-west-3a"].id
  lab_cidrs      = local.lab_cidrs

  hosts = [
    for s in each.value.subnets : {
      name       = "${each.key}-${substr(s.az, -1, 1)}"
      subnet_id  = module.vpc[each.key].subnets["private-${s.az}"].id
      private_ip = cidrhost(s.cidr_block, 10)
    }
  ]

  default_tags = local.default_tags
}
