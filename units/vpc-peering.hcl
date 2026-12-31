# Peering connections with routes on both sides. Live units declare the two VPCs as dependencies.

terraform {
  source = "${get_repo_root()}/modules//network/vpc-peering"
}
