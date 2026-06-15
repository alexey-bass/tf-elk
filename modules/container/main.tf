resource "docker_image" "this" {
  name = var.image
  # Don't delete the image from the local cache on destroy — re-apply stays fast.
  keep_locally = true
}

resource "docker_container" "this" {
  name  = var.name
  image = docker_image.this.image_id
  env   = var.env

  ports {
    internal = var.internal_port
    external = var.external_port
  }

  networks_advanced {
    name = var.network_name
  }
}
