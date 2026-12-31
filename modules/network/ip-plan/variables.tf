#########################################
# variables.tf
#########################################

variable "base_cidr" {
  description = "Block the VPCs are carved from, usually one per environment (e.g. 10.0.0.0/12)"
  type        = string

  validation {
    condition     = can(cidrhost(var.base_cidr, 0))
    error_message = "base_cidr must be a valid IPv4 CIDR."
  }
}

variable "vpc_newbits" {
  description = "Bits added to base_cidr for each VPC: 4 turns a /12 into /16 VPCs. 0 uses base_cidr as the only VPC."
  type        = number
  default     = 4
}

variable "vpcs" {
  description = "VPC name => index inside base_cidr. Two VPCs with the same index fail at plan time."
  type        = map(number)

  validation {
    condition     = length(distinct(values(var.vpcs))) == length(var.vpcs)
    error_message = "Two VPCs share an index: their CIDRs would overlap."
  }

  validation {
    condition     = alltrue([for i in values(var.vpcs) : i >= 0 && floor(i) == i])
    error_message = "VPC indexes are whole numbers from 0."
  }
}

variable "azs" {
  description = "1 to 14 Availability Zones; each gets a public /24, a transit /28 and a private /20 per VPC"
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 1 && length(var.azs) <= 14
    error_message = "Use between 1 and 14 AZs: the private /20s start at the second /20 of the VPC."
  }
}
