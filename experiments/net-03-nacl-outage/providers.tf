#########################################
# providers.tf
#########################################

terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = merge(var.extra_tags, {
      ManagedBy   = "terraform"
      Project     = "proven-paths"
      Purpose     = "experiment"
      Experiment  = "net-03-nacl-outage"
      Owner       = var.lab_tags.owner
      DeleteAfter = var.lab_tags.delete_after
    })
  }
}
