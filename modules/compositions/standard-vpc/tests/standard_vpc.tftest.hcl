mock_provider "aws" {}

variables {
  name      = "data"
  env_block = "10.0.0.0/12"
  vpcs      = { app = 0, data = 1 }
  azs       = ["eu-west-3a", "eu-west-3b"]
}

run "vpc_from_its_index" {
  command = plan

  assert {
    condition     = output.vpc.cidr_block == "10.1.0.0/16" && output.subnets["private-eu-west-3b"].cidr_block == "10.1.32.0/20"
    error_message = "data is index 1 of 10.0.0.0/12: 10.1.0.0/16, private-b 10.1.32.0/20."
  }
}

run "unknown_name_fails" {
  command = plan

  variables {
    name = "cache"
  }

  expect_failures = [var.name]
}

run "duplicate_index_fails" {
  command = plan

  variables {
    vpcs = { app = 0, data = 0 }
  }

  expect_failures = [var.vpcs]
}
