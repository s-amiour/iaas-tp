output "frontend_name" {
  value = docker_network.frontend.name
}

output "backend_name" {
  value = docker_network.backend.name
}