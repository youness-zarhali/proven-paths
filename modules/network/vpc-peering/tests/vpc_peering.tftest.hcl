#########################################
# Plan-only tests with a mocked AWS provider: no AWS calls, no cost.
#########################################
# Run from the module folder: terraform init && terraform test

mock_provider "aws" {}

variables {
  peerings = [
    {
      name      = "app-shared"
      requester = { vpc_id = "vpc-app", cidr_block = "10.10.0.0/16", route_table_ids = ["rtb-app-a", "rtb-app-b"] }
      accepter  = { vpc_id = "vpc-shared", cidr_block = "10.20.0.0/16", route_table_ids = ["rtb-shared"] }
    },
  ]
}

####### Routes on both sides, one per route table #######

run "routes_on_both_sides" {
  command = plan

  assert {
    condition = output.routes["app-shared"] == {
      requester = ["10.20.0.0/16", "10.20.0.0/16"]
      accepter  = ["10.10.0.0/16"]
    }
    error_message = "Every requester route table needs a route to the accepter, and every accepter route table a route back."
  }
}

####### The forgotten return route, on purpose #######

run "no_accepter_routes_when_disabled" {
  command = plan

  variables {
    peerings = [
      {
        name                   = "app-shared"
        requester              = { vpc_id = "vpc-app", cidr_block = "10.10.0.0/16", route_table_ids = ["rtb-app"] }
        accepter               = { vpc_id = "vpc-shared", cidr_block = "10.20.0.0/16", route_table_ids = ["rtb-shared"] }
        create_accepter_routes = false
      },
    ]
  }

  assert {
    condition     = length(output.routes["app-shared"].accepter) == 0 && length(output.routes["app-shared"].requester) == 1
    error_message = "create_accepter_routes = false must drop only the return routes."
  }
}

####### Plan-time validations #######

run "overlapping_cidrs_fail" {
  command = plan

  variables {
    peerings = [
      {
        name      = "app-overlap"
        requester = { vpc_id = "vpc-app", cidr_block = "10.10.0.0/16", route_table_ids = [] }
        accepter  = { vpc_id = "vpc-shared", cidr_block = "10.10.128.0/17", route_table_ids = [] }
      },
    ]
  }

  expect_failures = [var.peerings]
}

run "duplicate_names_fail" {
  command = plan

  variables {
    peerings = [
      {
        name      = "same"
        requester = { vpc_id = "vpc-a", cidr_block = "10.10.0.0/16", route_table_ids = [] }
        accepter  = { vpc_id = "vpc-b", cidr_block = "10.20.0.0/16", route_table_ids = [] }
      },
      {
        name      = "same"
        requester = { vpc_id = "vpc-b", cidr_block = "10.20.0.0/16", route_table_ids = [] }
        accepter  = { vpc_id = "vpc-c", cidr_block = "10.30.0.0/16", route_table_ids = [] }
      },
    ]
  }

  expect_failures = [var.peerings]
}
