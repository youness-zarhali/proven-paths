#########################################
# outputs.tf
#########################################

output "hosts" {
  description = "app-a and alb-a: id, private IP, AZ"
  value       = module.hosts.hosts
}

output "private_nacl_inbound" {
  description = "Inbound rules of the private subnet's custom NACL (empty with the default NACL)"
  value       = { for k, r in aws_network_acl_rule.private_in : k => "${r.rule_action} tcp ${r.from_port}-${r.to_port} from ${r.cidr_block}" }
}

output "security_group_rules" {
  description = "Each rule's peer: a security group name or a CIDR"
  value       = module.security_groups.rules
}
