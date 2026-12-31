#########################################
# variables.tf
#########################################

variable "region" {
  description = "AWS Region for the lab"
  type        = string
  default     = "eu-west-3"
}

variable "create_test_hosts" {
  description = "Create the EC2 test hosts and Instance Connect Endpoints. Set to false on LocalStack."
  type        = bool
  default     = true
}

variable "create_return_routes" {
  description = "Experiment 2: set to false to drop the return routes in the shared VPC"
  type        = bool
  default     = true
}

variable "transitive_attempt" {
  description = "Experiment 3: route app <-> data through the shared VPC's peering connections"
  type        = bool
  default     = false
}

variable "direct_app_data" {
  description = "Experiment 4: create a direct app <-> data peering connection"
  type        = bool
  default     = false
}

variable "overlap_demo" {
  description = "Experiment 5: add a peering with an overlapping CIDR (plan must fail)"
  type        = bool
  default     = false
}

variable "vpc_cidrs" {
  description = "One /16 per VPC. Subnets and host addresses are derived from it, so the defaults reproduce the article's addresses."
  type = object({
    app    = string
    shared = string
    data   = string
  })
  default = {
    app    = "10.10.0.0/16"
    shared = "10.20.0.0/16"
    data   = "10.30.0.0/16"
  }

  ####### Each one is a private /16 #######
  validation {
    condition = alltrue([
      for c in values(var.vpc_cidrs) :
      can(cidrhost(c, 0)) &&
      try(tonumber(split("/", c)[1]) == 16 && cidrhost(c, 0) == split("/", c)[0], false) &&
      anytrue([
        for r in ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "100.64.0.0/10"] :
        try(cidrhost("${split("/", c)[0]}/${split("/", r)[1]}", 0) == split("/", r)[0], false)
      ])
    ])
    error_message = "Each VPC CIDR must be a network-aligned /16 inside 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 or 100.64.0.0/10."
  }

  ####### No two VPCs overlap #######
  # All blocks are aligned /16s, so two of them overlap only if they are equal.
  validation {
    condition     = length(distinct(values(var.vpc_cidrs))) == length(values(var.vpc_cidrs))
    error_message = "The three VPC CIDRs must not overlap."
  }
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
