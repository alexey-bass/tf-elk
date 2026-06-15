variable "name" {
  description = "Container name (also its DNS name on the network)"
  type        = string

  validation {
    condition     = length(var.name) > 0
    error_message = "Container name must not be empty."
  }
}

variable "image" {
  description = "Full image reference including tag, e.g. docker.elastic.co/kibana/kibana:9.4.2"
  type        = string

  validation {
    condition     = can(regex(":[^/]+$", var.image))
    error_message = "Image must include an explicit tag (no implicit :latest)."
  }
}

variable "env" {
  description = "Environment variables as KEY=value strings"
  type        = list(string)
  default     = []
}

variable "internal_port" {
  description = "Port the process listens on inside the container"
  type        = number

  validation {
    condition     = var.internal_port >= 1 && var.internal_port <= 65535
    error_message = "internal_port must be between 1 and 65535."
  }
}

variable "external_port" {
  description = "Host port to publish the container port on"
  type        = number

  validation {
    condition     = var.external_port >= 1 && var.external_port <= 65535
    error_message = "external_port must be between 1 and 65535."
  }
}

variable "network_name" {
  description = "Docker network to attach the container to"
  type        = string
}
