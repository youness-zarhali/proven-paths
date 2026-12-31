#########################################
# alb -> app -> db, by reference
#########################################

module "security_groups" {
  source = "../../modules/network/security-groups"

  vpc_id = module.vpc.vpc.id

  security_groups = {
    alb = {
      description = "Load balancer tier"
      ingress     = [{ description = "HTTPS from the internet", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "0.0.0.0/0" }]
      egress      = [{ description = "To the app tier", ip_protocol = "tcp", from_port = 8080, to_port = 8080, security_group = "app" }]
    }
    app = {
      description = "App tier"
      ingress     = [{ description = "From the load balancer tier", ip_protocol = "tcp", from_port = 8080, to_port = 8080, security_group = "alb" }]
      egress = [
        { description = "To the database tier", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "db" },
        { description = "HTTPS to external APIs", ip_protocol = "tcp", from_port = 443, to_port = 443, cidr_ipv4 = "0.0.0.0/0" },
      ]
    }
    db = {
      description = "Database tier"
      ingress     = [{ description = "Postgres from the app tier only", ip_protocol = "tcp", from_port = 5432, to_port = 5432, security_group = "app" }]
    }
  }
}
