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
  description = "VPC CIDR; subnets come from the part 1 plan (public /24, private /20 per AZ)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Two AZs: app-a runs in the first, app-b in the second"
  type        = list(string)
  default     = ["eu-west-3a", "eu-west-3b"]

  validation {
    condition     = length(var.azs) == 2
    error_message = "This experiment uses exactly two AZs."
  }
}

variable "nat_layout" {
  description = "single (dev), per_az (prod) or regional"
  type        = string
  default     = "single"

  validation {
    condition     = contains(["single", "per_az", "regional"], var.nat_layout)
    error_message = "nat_layout must be single, per_az or regional."
  }
}

variable "failed_azs" {
  description = "Simulated AZ failure: routes through a NAT gateway in these AZs are removed"
  type        = list(string)
  default     = []
}
