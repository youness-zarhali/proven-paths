#########################################
# variables.tf
#########################################

variable "vpc_name" {
  description = "Name of the VPC, used as a prefix"
  type        = string
}

variable "vpc_id" {
  description = "VPC where the hosts live"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR of the VPC (the endpoint can only SSH inside it)"
  type        = string
}

variable "eice_subnet_id" {
  description = "Subnet for the EC2 Instance Connect Endpoint"
  type        = string
}

variable "lab_cidrs" {
  description = "CIDRs allowed to ping the hosts"
  type        = list(string)
}

variable "hosts" {
  description = "Test hosts to create. security_group_ids are added to the module's own group (SSH from the endpoint, ICMP from lab_cidrs)."
  type = list(object({
    name               = string
    subnet_id          = string
    private_ip         = optional(string)
    user_data          = optional(string)
    security_group_ids = optional(list(string), [])
  }))
}

variable "instance_type" {
  description = "Instance type for the test hosts (Amazon Linux 2023, arm64)"
  type        = string
  default     = "t4g.nano"
}

variable "default_tags" {
  description = "Tags applied to every resource"
  type        = map(string)
  default     = {}
}
