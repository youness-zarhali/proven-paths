include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "unit" {
  path = "${get_repo_root()}/units/standard-vpc.hcl"
}

inputs = {
  name = "shared"
}
