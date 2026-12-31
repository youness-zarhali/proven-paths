#########################################
# Experiment net-01: plan CIDRs so they never overlap
#########################################

module "plan" {
  source   = "../../modules/network/ip-plan"
  for_each = var.env_blocks

  base_cidr = each.value
  vpcs      = var.vpcs
  azs       = var.azs
}

locals {
  published_azs = var.published.azs

  layouts = {
    published = {
      cidr_block = var.published.cidr_block
      subnets = concat(
        [for i, az in local.published_azs : { type = "public", az = az, cidr_block = cidrsubnet(var.published.cidr_block, 5, i) }],
        [for i, az in local.published_azs : { type = "private", az = az, cidr_block = cidrsubnet(var.published.cidr_block, 5, i + length(local.published_azs)) }],
      )
    }
    plan = {
      cidr_block = module.plan[var.plan_vpc.env].vpc_cidrs[var.plan_vpc.name]
      subnets    = module.plan[var.plan_vpc.env].subnets[var.plan_vpc.name]
    }
  }

  all_vpc_cidrs = merge([for env, p in module.plan : { for name, cidr in p.vpc_cidrs : "${env}/${name}" => cidr }]...)
  vpc_keys      = keys(local.all_vpc_cidrs)

  vpc_overlaps = flatten([
    for i, a in local.vpc_keys : [
      for j, b in local.vpc_keys : "${a} ${b}" if j > i && cidrhost(
        format("%s/%d", split("/", local.all_vpc_cidrs[a])[0], min(tonumber(split("/", local.all_vpc_cidrs[a])[1]), tonumber(split("/", local.all_vpc_cidrs[b])[1]))), 0
        ) == cidrhost(
        format("%s/%d", split("/", local.all_vpc_cidrs[b])[0], min(tonumber(split("/", local.all_vpc_cidrs[a])[1]), tonumber(split("/", local.all_vpc_cidrs[b])[1]))), 0
      )
    ]
  ])
}

module "vpc" {
  source   = "../../modules/network/vpc"
  for_each = { for k, l in local.layouts : k => l if contains(var.layouts, k) }

  vpc_configuration = {
    name       = "net01-${each.key}"
    cidr_block = each.value.cidr_block
  }
  subnets = each.value.subnets
}

####### Experiment 4 #######
# Plain resources on purpose: the vpc-peering module would refuse this at plan time.

resource "aws_vpc" "overlap" {
  #checkov:skip=CKV2_AWS_11:Throwaway VPCs for the overlap demo, destroyed within a minute
  #checkov:skip=CKV2_AWS_12:Throwaway VPCs for the overlap demo, destroyed within a minute
  for_each = var.overlap_demo ? toset(["team-a", "team-b"]) : toset([])

  cidr_block = var.overlap_cidr

  tags = { Name = "net01-${each.key}" }
}

resource "aws_vpc_peering_connection" "overlap" {
  count = var.overlap_demo ? 1 : 0

  vpc_id      = aws_vpc.overlap["team-a"].id
  peer_vpc_id = aws_vpc.overlap["team-b"].id
  auto_accept = true

  tags = { Name = "net01-team-a-team-b" }
}
