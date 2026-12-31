#########################################
# variables.tf
#########################################

variable "region" {
  description = "AWS Region for the lab"
  type        = string
  default     = "eu-west-3"
}

variable "lab_tags" {
  description = "Tags that identify the lab and when it can be deleted. Applied to every resource through the provider's default_tags."
  type = object({
    owner        = string
    delete_after = string
  })

  validation {
    condition     = length(trimspace(var.lab_tags.owner)) > 0
    error_message = "lab_tags.owner must not be empty."
  }

  validation {
    condition     = can(regex("^\\d{4}-\\d{2}-\\d{2}$", var.lab_tags.delete_after))
    error_message = "lab_tags.delete_after must be a date like 2026-01-31."
  }
}

variable "extra_tags" {
  description = "Extra tags required by your account (set them in terraform.tfvars, not in code)"
  type        = map(string)
  default     = {}
}

variable "vpc_cidr" {
  description = "VPC CIDR; subnets come from the part 1 plan"
  type        = string
  default     = "10.0.0.0/16"
}

variable "az" {
  description = "The lab uses one AZ"
  type        = string
  default     = "eu-west-3a"
}

variable "nacl_version" {
  description = "NACL on the private subnet: default (AWS default NACL), published (the first version's bug) or fixed"
  type        = string
  default     = "default"

  validation {
    condition     = contains(["default", "published", "fixed"], var.nacl_version)
    error_message = "nacl_version must be default, published or fixed."
  }
}
