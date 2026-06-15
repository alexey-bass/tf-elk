variable "name" {
  description = "Name of the Docker network"
  type        = string

  validation {
    condition     = length(var.name) > 0
    error_message = "Network name must not be empty."
  }
}
