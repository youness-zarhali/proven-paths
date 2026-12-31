#########################################
# variables.tf
#########################################

variable "name" {
  description = "Name of this VPC; must be a key of vpcs"
  type        = string

  validation {
    condition     = contains(keys(var.vpcs), var.name)
    error_message = "name must have an index in vpcs (live/ip-plan.hcl)."
  }
}

variable "env_block" {
  description = "The environment's block from the IP plan, e.g. 10.0.0.0/12"
  type        = string
}

variable "vpcs" {
  description = "Every VPC of the environment => index. Passed whole so a duplicate index fails here too."
  type        = map(number)

  validation {
    condition     = length(distinct(values(var.vpcs))) == length(var.vpcs)
    error_message = "Two VPCs share an index in live/ip-plan.hcl: their CIDRs would overlap."
  }
}

variable "azs" {
  description = "AZs for the subnets"
  type        = list(string)
}

variable "internet_gateway" {
  description = "Attach an internet gateway"
  type        = bool
  default     = false
}

variable "nat_layout" {
  description = "none, single, per_az or regional (needs internet_gateway)"
  type        = string
  default     = "none"
}

variable "default_tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default     = {}
}
