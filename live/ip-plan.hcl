# The IP plan (ADR 0001): one block per environment, one index per VPC.
# The only place a VPC gets its range: add an index here, then its unit.

locals {
  env_blocks = {
    prod    = "10.0.0.0/12"
    nonprod = "10.16.0.0/12"
    shared  = "10.32.0.0/12"
  }

  vpcs = {
    prod    = { app = 0, data = 1 }
    nonprod = { app = 0, data = 1 }
    shared  = { shared = 0 }
  }
}
