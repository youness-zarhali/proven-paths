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

####### The IP plan #######

variable "env_blocks" {
  description = "One block per environment; every VPC is carved from its environment's block"
  type        = map(string)
  default = {
    prod    = "10.0.0.0/12"
    nonprod = "10.16.0.0/12"
    shared  = "10.32.0.0/12"
  }

  validation {
    condition = alltrue([for c in values(var.env_blocks) : can(cidrhost(c, 0))]) && length(distinct(values(var.env_blocks))) == length(var.env_blocks) && alltrue([
      for a in values(var.env_blocks) : alltrue([
        for b in values(var.env_blocks) : a == b || cidrhost(
          format("%s/%d", split("/", a)[0], min(tonumber(split("/", a)[1]), tonumber(split("/", b)[1]))), 0
          ) != cidrhost(
          format("%s/%d", split("/", b)[0], min(tonumber(split("/", a)[1]), tonumber(split("/", b)[1]))), 0
        )
      ])
    ])
    error_message = "Environment blocks must be valid CIDRs that don't overlap."
  }
}

variable "vpcs" {
  description = "VPC name => index inside its environment block (0-15 for /16 VPCs in a /12)"
  type        = map(number)
  default     = { app = 0, data = 1, shared = 2 }
}

variable "azs" {
  description = "AZs of the new plan"
  type        = list(string)
  default     = ["eu-west-3a", "eu-west-3b"]
}

####### What to deploy #######

variable "layouts" {
  description = "VPCs to deploy: published (the first version's /21 layout) and/or plan (one VPC of the new plan)"
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for l in var.layouts : contains(["published", "plan"], l)])
    error_message = "layouts can only contain published and plan."
  }
}

variable "plan_vpc" {
  description = "Which VPC of the plan to deploy with layouts = [\"plan\"]"
  type = object({
    env  = optional(string, "prod")
    name = optional(string, "app")
  })
  default = {}
}

variable "published" {
  description = "The first version's layout: /21 public and private subnets in each AZ"
  type = object({
    cidr_block = optional(string, "10.0.0.0/16")
    azs        = optional(list(string), ["eu-west-3a", "eu-west-3b", "eu-west-3c"])
  })
  default = {}
}

####### Experiment 4: two teams, one default CIDR #######

variable "overlap_demo" {
  description = "Create two VPCs with the same CIDR and request a peering between them"
  type        = bool
  default     = false
}

variable "overlap_cidr" {
  description = "The CIDR both teams picked"
  type        = string
  default     = "10.0.0.0/16"
}
