#########################################
# variables.tf
#########################################

variable "peerings" {
  description = "Peering connections to create, with the route tables to update on each side. Validated: unique names, no overlapping CIDRs. Set create_requester_routes or create_accepter_routes to false only to reproduce a missing route."
  type = list(object({
    name = string

    requester = object({
      vpc_id          = string
      cidr_block      = string
      route_table_ids = list(string)
    })

    accepter = object({
      vpc_id          = string
      cidr_block      = string
      route_table_ids = list(string)
    })

    allow_remote_vpc_dns_resolution = optional(bool, true)

    # Set one of these to false to reproduce the "forgot the return route" failure.
    create_requester_routes = optional(bool, true)
    create_accepter_routes  = optional(bool, true)
  }))

  ####### Peering names must be unique #######
  validation {
    condition     = length(distinct([for p in var.peerings : p.name])) == length(var.peerings)
    error_message = "Each peering must have a unique name."
  }

  ####### No overlapping CIDRs #######
  # Two CIDRs overlap if they share the same network address once both are
  # truncated to the shorter prefix. Catch it at plan time instead of waiting
  # for AWS to put the peering connection in the "failed" state.
  validation {
    condition = alltrue([
      for p in var.peerings :
      cidrhost(
        format("%s/%d", split("/", p.requester.cidr_block)[0], min(tonumber(split("/", p.requester.cidr_block)[1]), tonumber(split("/", p.accepter.cidr_block)[1]))),
        0
        ) != cidrhost(
        format("%s/%d", split("/", p.accepter.cidr_block)[0], min(tonumber(split("/", p.requester.cidr_block)[1]), tonumber(split("/", p.accepter.cidr_block)[1]))),
        0
      )
    ])
    error_message = "Requester and accepter CIDR blocks overlap. VPC peering does not support overlapping CIDRs, even partially."
  }
}

variable "default_tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default     = {}
}
