#########################################
# variables.tf
#########################################

variable "vpc_configuration" {
  description = "VPC settings: name, CIDR, DNS, internet gateway and NAT layout (none, single, per_az or regional). A NAT gateway needs internet_gateway = true; per_az needs a public subnet in every private AZ. nat_failed_azs simulates an AZ failure in experiments."
  type = object({
    name                 = string
    cidr_block           = string
    enable_dns_support   = optional(bool, true)
    enable_dns_hostnames = optional(bool, true)
    internet_gateway     = optional(bool, false)
    nat_layout           = optional(string, "none")
    # Failure drill: routes through a NAT gateway in these AZs are removed, as if the AZ were lost.
    nat_failed_azs = optional(list(string), [])
  })

  validation {
    condition     = can(cidrhost(var.vpc_configuration.cidr_block, 0))
    error_message = "cidr_block must be a valid IPv4 CIDR, for example 10.10.0.0/16."
  }

  validation {
    condition     = contains(["none", "single", "per_az", "regional"], var.vpc_configuration.nat_layout)
    error_message = "nat_layout must be none, single, per_az or regional."
  }

  validation {
    condition     = var.vpc_configuration.nat_layout == "none" || var.vpc_configuration.internet_gateway
    error_message = "A NAT gateway needs internet_gateway = true."
  }
}

variable "subnets" {
  description = "Subnets to create: type is public, private or transit, one subnet per type and AZ"
  type = list(object({
    type       = string
    az         = string
    cidr_block = string
  }))

  validation {
    condition     = alltrue([for s in var.subnets : contains(["public", "private", "transit"], s.type)])
    error_message = "Each subnet type must be public, private or transit."
  }

  validation {
    condition     = length(distinct([for s in var.subnets : "${s.type}-${s.az}"])) == length(var.subnets)
    error_message = "Only one subnet per type and AZ."
  }
}

variable "default_tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default     = {}
}
