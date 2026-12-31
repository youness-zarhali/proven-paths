include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "unit" {
  path = "${get_repo_root()}/units/security-groups.hcl"
}

dependency "vpc" {
  config_path = "../vpc-app"

  mock_outputs                            = { vpc = { id = "vpc-mock-app" } }
  mock_outputs_allowed_terraform_commands = ["init", "validate", "plan", "providers"]
  skip_outputs                            = get_env("PROVEN_PATHS_OFFLINE", "false") == "true"
}

inputs = {
  vpc_id = dependency.vpc.outputs.vpc.id
}
