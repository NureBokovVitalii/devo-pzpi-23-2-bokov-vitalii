terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0.0"
    }
  }
}

provider "docker" {}

resource "docker_network" "lab" {
  name = "terraform-lab-net"
}

resource "docker_image" "nginx" {
  name         = "nginx:alpine"
  keep_locally = false
}

resource "docker_container" "nginx" {
  image = docker_image.nginx.image_id
  name  = "terraform-managed-nginx"

  ports {
    internal = 80
    external = 8082
  }

  networks_advanced {
    name = docker_network.lab.id
  }
}

output "container_id" {
  value = docker_container.nginx.id
}

output "url" {
  value = "http://localhost:${docker_container.nginx.ports[0].external}"
}
