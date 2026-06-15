output "elasticsearch_url" {
  description = "Elasticsearch HTTP endpoint on the host"
  value       = "http://localhost:${var.elasticsearch_port}"
}

output "kibana_url" {
  description = "Kibana UI on the host"
  value       = "http://localhost:${var.kibana_port} (give Kibana ~30-60s after apply before it responds)"
}

# The password variables are marked sensitive, so Terraform would print these
# as <sensitive> unless deliberately unmasked. nonsensitive() is fine here:
# the defaults live in plain text in variables.tf anyway (local dev only).
output "elastic_password" {
  description = "Password for the elastic superuser — your Kibana login"
  value       = nonsensitive(var.elastic_password)
}

output "kibana_system_password" {
  description = "Password for the kibana_system service user (Kibana's own ES connection)"
  value       = nonsensitive(var.kibana_system_password)
}
