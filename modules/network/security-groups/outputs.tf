#########################################
# outputs.tf
#########################################

output "ids" {
  description = "Security group name => id"
  value       = { for k, sg in aws_security_group.this : k => sg.id }
}

output "rules" {
  description = "Group => ingress / egress => rule description => peer (a group name or a CIDR), known at plan time"
  value = {
    for name in keys(var.security_groups) : name => {
      ingress = { for k, r in local.rules.ingress : r.description => coalesce(r.security_group, r.cidr_ipv4) if r.group == name }
      egress  = { for k, r in local.rules.egress : r.description => coalesce(r.security_group, r.cidr_ipv4) if r.group == name }
    }
  }
}
