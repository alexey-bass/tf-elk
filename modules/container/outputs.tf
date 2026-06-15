output "id" {
  description = "ID of the container"
  value       = docker_container.this.id
}

output "name" {
  description = "Container name — usable as a hostname by other containers on the same network"
  value       = docker_container.this.name
}
