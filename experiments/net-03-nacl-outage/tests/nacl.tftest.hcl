mock_provider "aws" {
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-12345678" }
  }
}

# Pinned here because terraform test also reads terraform.tfvars.
variables {
  lab_tags     = { owner = "test", delete_after = "2026-01-31" }
  vpc_cidr     = "10.0.0.0/16"
  nacl_version = "default"
}

run "default_nacl_means_no_custom_nacl" {
  command = plan

  assert {
    condition     = length(aws_network_acl.private) == 0
    error_message = "default must leave the subnet on the VPC's default NACL."
  }
}

run "published_nacl_only_trusts_the_vpc" {
  command = plan

  variables {
    nacl_version = "published"
  }

  assert {
    condition     = output.private_nacl_inbound == { "90" = "allow tcp 22-22 from 10.0.0.0/24", "100" = "allow tcp 1024-65535 from 10.0.0.0/16" }
    error_message = "The published NACL must reproduce the bug: replies allowed from the VPC range only."
  }
}

run "fixed_nacl_accepts_replies_from_the_internet" {
  command = plan

  variables {
    nacl_version = "fixed"
  }

  assert {
    condition     = output.private_nacl_inbound == { "90" = "allow tcp 22-22 from 10.0.0.0/24", "100" = "allow tcp 1024-65535 from 0.0.0.0/0" }
    error_message = "The fix allows replies from any address on the ephemeral ports."
  }
}

run "tiers_use_references_not_cidrs" {
  command = plan

  assert {
    condition = (
      output.security_group_rules.app.ingress == { "From the load balancer tier" = "alb" } &&
      output.security_group_rules.db.ingress == { "Postgres from the app tier only" = "app" }
    )
    error_message = "Rules between tiers must reference security groups, not CIDRs."
  }
}
