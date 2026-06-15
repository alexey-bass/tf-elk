output "id" {
  description = "ID of the Docker network"
  value       = docker_network.this.id
}

output "name" {
  description = "Name of the Docker network, for attaching containers"
  value       = docker_network.this.name
}
