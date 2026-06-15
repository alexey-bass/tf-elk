# User-defined network: Docker's embedded DNS lets containers on it
# resolve each other by container name (the default bridge cannot).
resource "docker_network" "this" {
  name = var.name
}
