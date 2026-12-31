#########################################
# Plan-only tests with a mocked AWS provider: no AWS calls, no cost.
#########################################
# Run with: terraform test

mock_provider "aws" {}

# Pinned here because terraform test also reads terraform.tfvars.
variables {
  lab_tags = {
    owner        = "test"
    delete_after = "2026-01-31"
  }
  vpc_cidrs = {
    app    = "10.10.0.0/16"
    shared = "10.20.0.0/16"
    data   = "10.30.0.0/16"
  }
  create_return_routes = true
  transitive_attempt   = false
  direct_app_data      = false
  overlap_demo         = false
}

####### Routes on both sides of each peering #######

run "routes_on_both_sides" {
  command = plan

  assert {
    # shared has one private route table per AZ, so its side gets two routes.
    condition = module.peering.routes["app-shared"] == {
      requester = ["10.20.0.0/16"]
      accepter  = ["10.10.0.0/16", "10.10.0.0/16"]
    }
    error_message = "app-shared must route app -> shared and shared -> app."
  }

  assert {
    condition = module.peering.routes["shared-data"] == {
      requester = ["10.30.0.0/16", "10.30.0.0/16"]
      accepter  = ["10.20.0.0/16"]
    }
    error_message = "shared-data must route shared -> data and data -> shared."
  }
}

run "direct_app_data_adds_both_routes" {
  command = plan

  variables {
    direct_app_data = true
  }

  assert {
    condition = module.peering.routes["app-data"] == {
      requester = ["10.30.0.0/16"]
      accepter  = ["10.10.0.0/16"]
    }
    error_message = "app-data must route app -> data and data -> app."
  }
}

run "no_return_route_when_disabled" {
  command = plan

  variables {
    create_return_routes = false
  }

  assert {
    condition     = length(module.peering.routes["app-shared"].accepter) == 0
    error_message = "create_return_routes = false must drop the shared -> app route."
  }
}

####### Overlapping CIDRs fail at plan #######

# The overlap validation itself is tested in modules/network/vpc-peering/tests.

run "overlapping_vpc_cidrs_fail" {
  command = plan

  variables {
    vpc_cidrs = {
      app    = "10.10.0.0/16"
      shared = "10.10.0.0/16"
      data   = "10.30.0.0/16"
    }
  }

  expect_failures = [var.vpc_cidrs]
}

run "public_or_wrong_size_cidr_fails" {
  command = plan

  variables {
    vpc_cidrs = {
      app    = "8.8.0.0/16"
      shared = "10.20.0.0/17"
      data   = "10.30.1.0/16"
    }
  }

  expect_failures = [var.vpc_cidrs]
}
