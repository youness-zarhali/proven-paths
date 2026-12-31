include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "unit" {
  path = "${get_repo_root()}/units/vpc-peering.hcl"
}

dependency "app" {
  config_path = "../vpc-app"

  mock_outputs                            = { vpc = { id = "vpc-mock-app", name = "app", cidr_block = "10.0.0.0/16" }, route_table_ids = { "private-eu-west-3a" = "rtb-mock-app" } }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "providers"]
  skip_outputs                            = get_env("PROVEN_PATHS_OFFLINE", "false") == "true"
}

dependency "data" {
  config_path = "../vpc-data"

  mock_outputs                            = { vpc = { id = "vpc-mock-data", name = "data", cidr_block = "10.1.0.0/16" }, route_table_ids = { "private-eu-west-3a" = "rtb-mock-data" } }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "providers"]
  skip_outputs                            = get_env("PROVEN_PATHS_OFFLINE", "false") == "true"
}

inputs = {
  peerings = [
    {
      name = "app-data"
      requester = {
        vpc_id          = dependency.app.outputs.vpc.id
        cidr_block      = dependency.app.outputs.vpc.cidr_block
        route_table_ids = values(dependency.app.outputs.route_table_ids)
      }
      accepter = {
        vpc_id          = dependency.data.outputs.vpc.id
        cidr_block      = dependency.data.outputs.vpc.cidr_block
        route_table_ids = values(dependency.data.outputs.route_table_ids)
      }
    },
  ]
}
