#########################################
# main.tf
#########################################

locals {
  name       = var.vpc_configuration.name
  nat_layout = var.vpc_configuration.nat_layout

  public_azs  = sort(distinct([for s in var.subnets : s.az if s.type == "public"]))
  private_azs = sort(distinct([for s in var.subnets : s.az if s.type == "private"]))

  # Private subnets get one route table per AZ, so each AZ can use its own NAT gateway.
  route_table_key = { for s in var.subnets : "${s.type}-${s.az}" => s.type == "private" ? "private-${s.az}" : s.type }

  zonal_nat_azs = (
    local.nat_layout == "single" ? slice(local.public_azs, 0, min(1, length(local.public_azs))) :
    local.nat_layout == "per_az" ? local.public_azs : []
  )

  # AZ of the NAT gateway that serves each private AZ.
  nat_az = {
    for az in local.private_azs : az => (
      local.nat_layout == "single" ? try(local.public_azs[0], null) :
      contains(["per_az", "regional"], local.nat_layout) ? az : null
    )
  }

  nat_routes = {
    for az, nat_az in local.nat_az : az => nat_az
    if nat_az != null && !contains(var.vpc_configuration.nat_failed_azs, coalesce(nat_az, "none"))
  }
}

resource "aws_vpc" "this" {
  #checkov:skip=CKV2_AWS_11:Flow logs are billed per GB and not in the module yet; planned as an opt-in input
  cidr_block           = var.vpc_configuration.cidr_block
  enable_dns_support   = var.vpc_configuration.enable_dns_support
  enable_dns_hostnames = var.vpc_configuration.enable_dns_hostnames

  tags = merge(var.default_tags, { Name = local.name })

  lifecycle {
    precondition {
      condition     = !contains(["single", "per_az"], local.nat_layout) || length(local.public_azs) > 0
      error_message = "A zonal NAT gateway needs at least one public subnet."
    }
    precondition {
      condition     = local.nat_layout != "per_az" || alltrue([for az in local.private_azs : contains(local.public_azs, az)])
      error_message = "nat_layout = per_az needs a public subnet in every AZ that has a private subnet."
    }
  }
}

# No rules: nothing should ever use the default security group.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(var.default_tags, { Name = "${local.name}-default-unused" })
}

resource "aws_subnet" "this" {
  for_each = { for s in var.subnets : "${s.type}-${s.az}" => s }

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr_block
  availability_zone = each.value.az

  tags = merge(var.default_tags, {
    Name = "${local.name}-${each.key}"
    Type = each.value.type
  })
}

####### Route tables #######

resource "aws_route_table" "this" {
  for_each = toset(values(local.route_table_key))

  vpc_id = aws_vpc.this.id

  tags = merge(var.default_tags, { Name = "${local.name}-${each.key}" })
}

resource "aws_route_table_association" "this" {
  for_each = aws_subnet.this

  subnet_id      = each.value.id
  route_table_id = aws_route_table.this[local.route_table_key[each.key]].id
}

####### Internet gateway #######

resource "aws_internet_gateway" "this" {
  count = var.vpc_configuration.internet_gateway ? 1 : 0

  vpc_id = aws_vpc.this.id

  tags = merge(var.default_tags, { Name = local.name })
}

resource "aws_route" "public_internet" {
  count = var.vpc_configuration.internet_gateway && length(local.public_azs) > 0 ? 1 : 0

  route_table_id         = aws_route_table.this["public"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this[0].id
}

####### NAT gateways #######

resource "aws_eip" "nat" {
  for_each = toset(local.zonal_nat_azs)

  domain = "vpc"

  tags = merge(var.default_tags, { Name = "${local.name}-nat-${each.key}" })
}

resource "aws_nat_gateway" "zonal" {
  for_each = toset(local.zonal_nat_azs)

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.this["public-${each.key}"].id

  tags = merge(var.default_tags, { Name = "${local.name}-${each.key}" })

  depends_on = [aws_internet_gateway.this]
}

# Auto mode: AWS expands it to every AZ with workloads and allocates the Elastic IPs.
resource "aws_nat_gateway" "regional" {
  count = local.nat_layout == "regional" ? 1 : 0

  vpc_id            = aws_vpc.this.id
  availability_mode = "regional"

  tags = merge(var.default_tags, { Name = "${local.name}-regional" })

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route" "private_nat" {
  for_each = local.nat_routes

  route_table_id         = aws_route_table.this["private-${each.key}"].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = local.nat_layout == "regional" ? aws_nat_gateway.regional[0].id : aws_nat_gateway.zonal[each.value].id
}
