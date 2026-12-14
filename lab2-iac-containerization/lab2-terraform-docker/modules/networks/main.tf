resource "docker_network" "frontend" {
  name   = "${var.project}-frontend"
  driver = "bridge"

  ipam_config {
    subnet = var.frontend_subnet
  }

  dynamic "labels" {
    for_each = var.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}

resource "docker_network" "backend" {
  name     = "${var.project}-backend"
  driver   = "bridge"
  internal = true          # no route outside: like a private subnet without NAT

  ipam_config {
    subnet = var.backend_subnet
  }

  dynamic "labels" {
    for_each = var.labels
    content {
      label = labels.key
      value = labels.value
    }
  }

  lifecycle {
    precondition {
      condition     = var.frontend_subnet != var.backend_subnet
      error_message = "frontend_subnet and backend_subnet must be different."
    }
  }
}