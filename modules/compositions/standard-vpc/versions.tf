#########################################
# versions.tf
#########################################
# 1.9+ for a validation that reads two variables.

terraform {
  required_version = ">= 1.9.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}
