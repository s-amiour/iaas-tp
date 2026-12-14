variable "docker_host" {
  description = "Docker Engine endpoint used by the provider"
  type        = string
  default     = "unix:///var/run/docker.sock"

  validation {
    condition     = can(regex("^(unix|ssh|tcp)://", var.docker_host))
    error_message = "docker_host must start with unix://, ssh:// or tcp:// (e.g. ssh://ubuntu@192.168.56.20)."
  }
}

variable "project" {
  description = "Project name: prefix of every object and value of the label project=<name>"
  type        = string
  default     = "notes"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,15}$", var.project))
    error_message = "project must be 3-16 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "frontend_subnet" {
  description = "CIDR of the public-like frontend Docker network"
  type        = string
  default     = "172.30.1.0/24"

  validation {
    condition     = can(cidrnetmask(var.frontend_subnet)) && startswith(var.frontend_subnet, "172.30.")
    error_message = "frontend_subnet must be a valid CIDR inside 172.30.0.0/16 (no overlap with Lab 1, NAT, host-only or Docker's default bridge)."
  }
}

variable "backend_subnet" {
  description = "CIDR of the internal backend Docker network"
  type        = string
  default     = "172.30.2.0/24"

  validation {
    condition     = can(cidrnetmask(var.backend_subnet)) && startswith(var.backend_subnet, "172.30.")
    error_message = "backend_subnet must be a valid CIDR inside 172.30.0.0/16 (no overlap with Lab 1, NAT, host-only or Docker's default bridge)."
  }
}

variable "proxy_port" {
  description = "Port published on dockerhost for the proxy"
  type        = number
  default     = 8080

  validation {
    condition     = var.proxy_port >= 1024 && var.proxy_port <= 65535
    error_message = "proxy_port must be an unprivileged port between 1024 and 65535 (80 is not allowed)."
  }
}

variable "proxy_bind_ip" {
  description = "Address the published proxy port listens on: 0.0.0.0 = all interfaces (reachable from the laptop), 127.0.0.1 = VM only"
  type        = string
  default     = "0.0.0.0"

  validation {
    condition     = can(cidrhost("${var.proxy_bind_ip}/32", 0))
    error_message = "proxy_bind_ip must be a valid IPv4 address, e.g. 0.0.0.0 or 127.0.0.1."
  }
}

variable "postgres_image" {
  description = "PostgreSQL image, with a pinned tag"
  type        = string
  default     = "postgres:16-alpine"

  validation {
    condition     = can(regex("^[a-z0-9./-]+:[A-Za-z0-9._-]+$", var.postgres_image)) && !endswith(var.postgres_image, ":latest")
    error_message = "postgres_image must have an explicit tag, not :latest (e.g. postgres:16-alpine)."
  }
}

variable "nginx_image" {
  description = "Nginx image for the reverse proxy, with a pinned tag"
  type        = string
  default     = "nginx:1.27-alpine"

  validation {
    condition     = can(regex("^[a-z0-9./-]+:[A-Za-z0-9._-]+$", var.nginx_image)) && !endswith(var.nginx_image, ":latest")
    error_message = "nginx_image must have an explicit tag, not :latest (e.g. nginx:1.27-alpine)."
  }
}

variable "host_ip" {
  description = "Host-only address of dockerhost, used in outputs (URL)"
  type        = string
  default     = "192.168.56.20"

  validation {
    condition     = can(cidrhost("${var.host_ip}/32", 0))
    error_message = "host_ip must be a valid IPv4 address."
  }
}