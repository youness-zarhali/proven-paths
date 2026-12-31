# One lab account today. Role ARNs for other accounts come from the environment, never from Git.

locals {
  name     = "lab"
  role_arn = get_env("PROVEN_PATHS_ROLE_ARN", "")
}
