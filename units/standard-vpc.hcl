# A VPC from the IP plan. Live units include this file and only set `name`.

locals {
  plan   = read_terragrunt_config(find_in_parent_folders("ip-plan.hcl")).locals
  region = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
  env    = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

terraform {
  source = "${get_repo_root()}/modules//compositions/standard-vpc"
}

inputs = {
  env_block        = local.plan.env_blocks[local.env.name]
  vpcs             = local.plan.vpcs[local.env.name]
  azs              = local.region.azs
  internet_gateway = local.env.nat_layout != "none"
  nat_layout       = local.env.nat_layout
}
