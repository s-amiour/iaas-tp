output "url" {
  description = "Notes application, from the laptop"
  value       = "http://${var.host_ip}:${var.proxy_port}/"
}

output "containers" {
  value = [docker_container.proxy.name, docker_container.app.name, docker_container.db.name]
}