mock_provider "aws" {
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-12345678" }
  }
}

# Pinned here because terraform test also reads terraform.tfvars.
variables {
  lab_tags   = { owner = "test", delete_after = "2026-01-31" }
  vpc_cidr   = "10.0.0.0/16"
  nat_layout = "single"
  failed_azs = []
}

run "single_nat_shared_by_both_azs" {
  command = plan

  assert {
    condition     = output.nat_routes == { "eu-west-3a" = "eu-west-3a", "eu-west-3b" = "eu-west-3a" }
    error_message = "single: both private route tables use the NAT gateway in AZ a."
  }
}

run "per_az_nat" {
  command = plan

  variables {
    nat_layout = "per_az"
  }

  assert {
    condition     = output.nat_routes == { "eu-west-3a" = "eu-west-3a", "eu-west-3b" = "eu-west-3b" }
    error_message = "per_az: each private route table uses its own AZ's NAT gateway."
  }
}

run "az_a_failure_with_single_nat" {
  command = plan

  variables {
    failed_azs = ["eu-west-3a"]
  }

  assert {
    condition     = output.nat_routes == {}
    error_message = "Losing AZ a with a single NAT gateway must cut egress in both AZs."
  }
}

run "az_a_failure_with_per_az_nat" {
  command = plan

  variables {
    nat_layout = "per_az"
    failed_azs = ["eu-west-3a"]
  }

  assert {
    condition     = output.nat_routes == { "eu-west-3b" = "eu-west-3b" }
    error_message = "Losing AZ a with per_az NAT must leave AZ b's egress."
  }
}

run "hosts_use_the_article_addresses" {
  command = plan

  assert {
    condition     = module.hosts.hosts["app-a"].private_ip == "10.0.16.10" && module.hosts.hosts["app-b"].private_ip == "10.0.32.10"
    error_message = "app-a and app-b sit at .10 of the private /20s."
  }
}
