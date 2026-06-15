variable "elastic_version" {
  description = "Elasticsearch/Kibana image tag. Elastic publishes no 'latest' tag, so we pin an exact version."
  type        = string
  default     = "9.4.2"

  validation {
    condition     = can(regex("^9\\.", var.elastic_version))
    error_message = "This setup is written for the 9.x series."
  }
}

variable "elastic_password" {
  description = "Password for the built-in elastic superuser — your Kibana login. Local dev default; override in a *.local.tfvars for anything beyond that."
  type        = string
  default     = "elastic"
  sensitive   = true

  validation {
    condition     = length(var.elastic_password) >= 6
    error_message = "Elasticsearch requires passwords of at least 6 characters."
  }
}

variable "kibana_system_password" {
  description = "Password for the kibana_system service user (Kibana's own connection to ES — not a login for humans)"
  type        = string
  default     = "kibana"
  sensitive   = true

  validation {
    condition     = length(var.kibana_system_password) >= 6
    error_message = "Elasticsearch requires passwords of at least 6 characters."
  }
}

variable "elasticsearch_port" {
  description = "Host port Elasticsearch is published on (container always listens on 9200 internally)"
  type        = number
  default     = 9200
}

variable "kibana_port" {
  description = "Host port Kibana is published on (container always listens on 5601 internally)"
  type        = number
  default     = 5601
}
