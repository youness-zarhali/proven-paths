#########################################
# outputs.tf
#########################################

output "hosts" {
  description = "Per host: id, private_ip, az"
  value = {
    for k, i in aws_instance.this : k => {
      id         = i.id
      private_ip = i.private_ip
      az         = i.availability_zone
    }
  }
}

output "eice_id" {
  description = "EC2 Instance Connect Endpoint id"
  value       = aws_ec2_instance_connect_endpoint.this.id
}
