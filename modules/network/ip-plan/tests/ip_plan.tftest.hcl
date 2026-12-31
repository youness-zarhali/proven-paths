variables {
  base_cidr = "10.0.0.0/12"
  vpcs      = { app = 0, data = 1, shared = 2 }
  azs       = ["eu-west-3a", "eu-west-3b"]
}

run "article_addresses" {
  command = plan

  assert {
    condition     = output.vpc_cidrs == { app = "10.0.0.0/16", data = "10.1.0.0/16", shared = "10.2.0.0/16" }
    error_message = "VPC indexes 0, 1, 2 in 10.0.0.0/12 must give 10.0, 10.1 and 10.2 /16s."
  }

  assert {
    condition = [for s in output.subnets["app"] : s.cidr_block] == [
      "10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/28", "10.0.2.16/28", "10.0.16.0/20", "10.0.32.0/20",
    ]
    error_message = "app subnets must match the article's plan."
  }
}

run "usable_addresses" {
  command = plan

  assert {
    # Per VPC: 2 x 251 + 2 x 11 + 2 x 4091
    condition     = output.summary == { subnets = 18, reserved = 90, usable = 3 * 8706 }
    error_message = "Unexpected address count."
  }
}

run "three_azs_do_not_overlap" {
  command = plan

  variables {
    azs = ["eu-west-3a", "eu-west-3b", "eu-west-3c"]
  }

  assert {
    condition = [for s in output.subnets["app"] : s.cidr_block] == [
      "10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24",
      "10.0.3.0/28", "10.0.3.16/28", "10.0.3.32/28",
      "10.0.16.0/20", "10.0.32.0/20", "10.0.48.0/20",
    ]
    error_message = "With 3 AZs the transit /28s move after the third public /24."
  }
}

run "single_vpc_from_its_own_cidr" {
  command = plan

  variables {
    base_cidr   = "10.0.0.0/16"
    vpc_newbits = 0
    vpcs        = { app = 0 }
  }

  assert {
    condition     = output.vpc_cidrs == { app = "10.0.0.0/16" }
    error_message = "vpc_newbits = 0 must use base_cidr as the VPC."
  }
}

run "duplicate_index_fails" {
  command = plan

  variables {
    vpcs = { app = 0, data = 0 }
  }

  expect_failures = [var.vpcs]
}
