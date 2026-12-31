#########################################
# variables.tf
#########################################

variable "vpc_id" {
  description = "VPC of the security groups"
  type        = string
}

variable "security_groups" {
  description = "Security groups by name. Each rule has a description (unique per group and direction, used as its key), ip_protocol, from_port, to_port and exactly one peer: security_group (another group of this map) or cidr_ipv4."
  type = map(object({
    description = string
    ingress = optional(list(object({
      description    = string
      ip_protocol    = string
      from_port      = optional(number)
      to_port        = optional(number)
      security_group = optional(string)
      cidr_ipv4      = optional(string)
    })), [])
    egress = optional(list(object({
      description    = string
      ip_protocol    = string
      from_port      = optional(number)
      to_port        = optional(number)
      security_group = optional(string)
      cidr_ipv4      = optional(string)
    })), [])
  }))

  validation {
    condition = alltrue(flatten([
      for g in values(var.security_groups) : [
        for r in concat(g.ingress, g.egress) : (r.security_group == null) != (r.cidr_ipv4 == null)
      ]
    ]))
    error_message = "Each rule needs exactly one peer: security_group or cidr_ipv4."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.security_groups) : [
        for r in concat(g.ingress, g.egress) : r.security_group == null || contains(keys(var.security_groups), coalesce(r.security_group, "-"))
      ]
    ]))
    error_message = "A rule references a security group that isn't in security_groups."
  }

  # Rules are keyed by description, so two rules on the same ports can't collide.
  validation {
    condition = alltrue(flatten([
      for g in values(var.security_groups) : [
        length(distinct([for r in g.ingress : r.description])) == length(g.ingress),
        length(distinct([for r in g.egress : r.description])) == length(g.egress),
      ]
    ]))
    error_message = "Rule descriptions must be unique per group and direction."
  }
}

variable "default_tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default     = {}
}
