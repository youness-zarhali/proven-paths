mock_provider "aws" {}

variables {
  vpc_id = "vpc-test"
  security_groups = {
    alb = {
      description = "Load balancer"
      ingress     = [{ description = "HTTPS from the internet", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "0.0.0.0/0" }]
      egress      = [{ description = "To the app tier", ip_protocol = "tcp", from_port = 8080, to_port = 8080, security_group = "app" }]
    }
    app = {
      description = "App tier"
      ingress     = [{ description = "From the load balancer", ip_protocol = "tcp", from_port = 8080, to_port = 8080, security_group = "alb" }]
      egress      = [{ description = "To the database", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "db" }]
    }
    db = {
      description = "Database"
      ingress     = [{ description = "Postgres from the app tier", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "app" }]
    }
  }
}

run "tiers_reference_each_other" {
  command = plan

  assert {
    condition     = output.rules.db.ingress == { "Postgres from the app tier" = "app" }
    error_message = "db must only accept the app tier, by reference."
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.this) == 3 && length(aws_vpc_security_group_egress_rule.this) == 2
    error_message = "One resource per rule."
  }
}

run "same_ports_two_sources_do_not_collide" {
  command = plan

  variables {
    security_groups = {
      web = {
        description = "Web"
        ingress = [
          { description = "HTTPS from office", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "10.0.0.0/16" },
          { description = "HTTPS from partner", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "10.50.0.0/16" },
        ]
      }
    }
  }

  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.this) == 2
    error_message = "Two rules on port 443 with different sources must both exist."
  }
}

run "rule_needs_exactly_one_peer" {
  command = plan

  variables {
    security_groups = {
      web = {
        description = "Web"
        ingress     = [{ description = "Both", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "0.0.0.0/0", security_group = "web" }]
      }
    }
  }

  expect_failures = [var.security_groups]
}

run "unknown_reference_fails" {
  command = plan

  variables {
    security_groups = {
      db = {
        description = "Database"
        ingress     = [{ description = "From app", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "app" }]
      }
    }
  }

  expect_failures = [var.security_groups]
}

run "duplicate_description_fails" {
  command = plan

  variables {
    security_groups = {
      web = {
        description = "Web"
        ingress = [
          { description = "HTTPS", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "10.0.0.0/16" },
          { description = "HTTPS", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "10.50.0.0/16" },
        ]
      }
    }
  }

  expect_failures = [var.security_groups]
}
