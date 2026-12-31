mock_provider "aws" {}

variables {
  vpc_configuration = {
    name             = "app"
    cidr_block       = "10.0.0.0/16"
    internet_gateway = true
  }
  subnets = [
    { type = "public", az = "eu-west-3a", cidr_block = "10.0.0.0/24" },
    { type = "public", az = "eu-west-3b", cidr_block = "10.0.1.0/24" },
    { type = "private", az = "eu-west-3a", cidr_block = "10.0.16.0/20" },
    { type = "private", az = "eu-west-3b", cidr_block = "10.0.32.0/20" },
    { type = "transit", az = "eu-west-3a", cidr_block = "10.0.2.0/28" },
  ]
}

run "one_private_route_table_per_az" {
  command = plan

  assert {
    condition     = toset(keys(aws_route_table.this)) == toset(["public", "transit", "private-eu-west-3a", "private-eu-west-3b"])
    error_message = "Expected one public, one transit and one private route table per AZ."
  }
}

run "single_nat_serves_every_az" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", internet_gateway = true, nat_layout = "single" }
  }

  assert {
    condition     = length(aws_nat_gateway.zonal) == 1 && output.nat_routes == { "eu-west-3a" = "eu-west-3a", "eu-west-3b" = "eu-west-3a" }
    error_message = "single: one NAT gateway in the first AZ, used by every private route table."
  }
}

run "per_az_nat_stays_in_its_az" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", internet_gateway = true, nat_layout = "per_az" }
  }

  assert {
    condition     = length(aws_nat_gateway.zonal) == 2 && output.nat_routes == { "eu-west-3a" = "eu-west-3a", "eu-west-3b" = "eu-west-3b" }
    error_message = "per_az: each private route table uses the NAT gateway in its own AZ."
  }
}

run "drill_single_nat_az_loss_cuts_every_az" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", internet_gateway = true, nat_layout = "single", nat_failed_azs = ["eu-west-3a"] }
  }

  assert {
    condition     = length(output.nat_routes) == 0
    error_message = "Losing the only NAT gateway's AZ must remove every private default route."
  }
}

run "drill_per_az_loss_cuts_one_az" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", internet_gateway = true, nat_layout = "per_az", nat_failed_azs = ["eu-west-3a"] }
  }

  assert {
    condition     = output.nat_routes == { "eu-west-3b" = "eu-west-3b" }
    error_message = "per_az: losing AZ a must leave AZ b's route in place."
  }
}

run "regional_nat_has_no_eip_or_subnet" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", internet_gateway = true, nat_layout = "regional" }
  }

  assert {
    condition     = length(aws_nat_gateway.regional) == 1 && length(aws_eip.nat) == 0 && length(output.nat_routes) == 2
    error_message = "regional: one VPC-level NAT gateway, no Elastic IP managed here, a route in each private AZ."
  }
}

run "nat_needs_an_internet_gateway" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", nat_layout = "single" }
  }

  expect_failures = [var.vpc_configuration]
}

run "per_az_needs_a_public_subnet_in_each_az" {
  command = plan

  variables {
    vpc_configuration = { name = "app", cidr_block = "10.0.0.0/16", internet_gateway = true, nat_layout = "per_az" }
    subnets = [
      { type = "public", az = "eu-west-3a", cidr_block = "10.0.0.0/24" },
      { type = "private", az = "eu-west-3a", cidr_block = "10.0.16.0/20" },
      { type = "private", az = "eu-west-3b", cidr_block = "10.0.32.0/20" },
    ]
  }

  expect_failures = [aws_vpc.this]
}
