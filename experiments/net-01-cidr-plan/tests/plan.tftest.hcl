mock_provider "aws" {}

# Pinned here because terraform test also reads terraform.tfvars.
variables {
  lab_tags     = { owner = "test", delete_after = "2026-01-31" }
  env_blocks   = { prod = "10.0.0.0/12", nonprod = "10.16.0.0/12", shared = "10.32.0.0/12" }
  vpcs         = { app = 0, data = 1, shared = 2 }
  azs          = ["eu-west-3a", "eu-west-3b"]
  layouts      = []
  published    = { cidr_block = "10.0.0.0/16" }
  overlap_cidr = "10.0.0.0/16"
  overlap_demo = false
}

run "whole_plan_counts" {
  command = plan

  assert {
    condition     = output.whole_plan == { subnets = 54, reserved = 270, usable = 78354 }
    error_message = "3 environments x 3 VPCs x 6 subnets: unexpected counts."
  }
}

run "no_overlap_across_environments" {
  command = plan

  assert {
    condition     = output.vpc_overlaps == []
    error_message = "Two VPCs of the plan overlap."
  }

  assert {
    condition     = output.vpc_cidrs.nonprod.app == "10.16.0.0/16" && output.vpc_cidrs.shared.shared == "10.34.0.0/16"
    error_message = "Each environment's VPCs must come from its own /12."
  }
}

run "every_subnet_fits_its_vpc" {
  command = plan

  assert {
    condition = alltrue(flatten([
      for env, vpcs in output.subnets : [
        for name, subnets in vpcs : [
          for s in subnets : cidrhost(format("%s/%s", split("/", s.cidr_block)[0], split("/", output.vpc_cidrs[env][name])[1]), 0) == split("/", output.vpc_cidrs[env][name])[0]
        ]
      ]
    ]))
    error_message = "A subnet falls outside its VPC."
  }
}

run "published_vs_plan" {
  command = plan

  assert {
    condition = output.layouts == {
      published = { cidr_block = "10.0.0.0/16", subnets = 6, reserved = 30, usable = 12258 }
      plan      = { cidr_block = "10.0.0.0/16", subnets = 6, reserved = 30, usable = 8706 }
    }
    error_message = "Unexpected layout comparison."
  }
}

run "overlapping_environments_fail" {
  command = plan

  variables {
    env_blocks = { prod = "10.0.0.0/12", nonprod = "10.8.0.0/16" }
  }

  expect_failures = [var.env_blocks]
}

run "nothing_deployed_by_default" {
  command = plan

  assert {
    condition     = length(output.deployed) == 0
    error_message = "No layout, no VPC."
  }
}
