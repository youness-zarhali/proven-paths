# Included by every live unit: remote state, provider and tags, written once.

terragrunt_version_constraint = ">= 1.2"

locals {
  common  = read_terragrunt_config(find_in_parent_folders("common.hcl")).locals
  account = read_terragrunt_config(find_in_parent_folders("account.hcl")).locals
  region  = read_terragrunt_config(find_in_parent_folders("region.hcl")).locals
  env     = read_terragrunt_config(find_in_parent_folders("env.hcl")).locals
}

# The bucket name comes from PROVEN_PATHS_STATE_BUCKET so no account ID is ever committed.
# PROVEN_PATHS_OFFLINE=true (make tg-validate) never touches the backend or AWS.
remote_state {
  backend      = "s3"
  disable_init = get_env("PROVEN_PATHS_OFFLINE", "false") == "true"

  config = {
    bucket       = get_env("PROVEN_PATHS_STATE_BUCKET")
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = local.region.name
    encrypt      = true
    use_lockfile = true
  }

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOT
    provider "aws" {
      region = "${local.region.name}"
    %{if local.account.role_arn != ""}
      assume_role {
        role_arn = "${local.account.role_arn}"
      }
    %{endif}
      default_tags {
        tags = ${jsonencode(merge(local.common.tags, { Environment = local.env.name, Unit = path_relative_to_include() }))}
      }
    }
  EOT
}
