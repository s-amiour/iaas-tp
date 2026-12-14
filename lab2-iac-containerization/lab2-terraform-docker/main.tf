locals {
  labels   = { project = var.project }
  app_name = "${var.project}-app"
  app_port = 5000
  db_name  = "notes"
  db_user  = "notes"
}

# networks
module "networks" {
  source          = "./modules/networks"
  project         = var.project
  frontend_subnet = var.frontend_subnet
  backend_subnet  = var.backend_subnet
  labels          = local.labels
}

# secret
resource "random_password" "db" {
  length  = 24
  special = false                     # avoids escaping problems in connection strings
}

# volume
resource "docker_volume" "pgdata" {
  name = "${var.project}-pgdata"

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}

# images
resource "docker_image" "postgres" {
  name         = var.postgres_image
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = var.nginx_image
  keep_locally = true
}

resource "docker_image" "app" {
  name = "${var.project}-app:local"

  build {
    context = "${path.module}/../lab-ch4-docker/app"
    label   = local.labels
  }

  # rebuild when a file of the app changes
  triggers = {
    src_hash = sha1(join("", [
      for f in fileset("${path.module}/../lab-ch4-docker/app", "**") :
      filesha1("${path.module}/../lab-ch4-docker/app/${f}")
    ]))
  }
}

# containers
resource "docker_container" "db" {
  name    = "${var.project}-db"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${local.db_name}",
    "POSTGRES_USER=${local.db_user}",
    "POSTGRES_PASSWORD=${random_password.db.result}",
  ]

  networks_advanced {
    name    = module.networks.backend_name
    aliases = ["db"]
  }

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}

resource "docker_container" "app" {
  name    = local.app_name
  image   = docker_image.app.image_id
  restart = "unless-stopped"

  env = [
    "DB_HOST=db",
    "DB_NAME=${local.db_name}",
    "DB_USER=${local.db_user}",
    "DB_PASSWORD=${random_password.db.result}",
    "PORT=${local.app_port}",
  ]

  networks_advanced {
    name = module.networks.frontend_name
  }

  networks_advanced {
    name = module.networks.backend_name
  }

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }

  depends_on = [docker_container.db]
}

resource "docker_container" "proxy" {
  name    = "${var.project}-proxy"
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  networks_advanced {
    name = module.networks.frontend_name
  }

  ports {
    internal = 80
    external = var.proxy_port
    ip       = var.proxy_bind_ip
  }

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/proxy/default.conf.tftpl", {
      app_name = docker_container.app.name
      app_port = local.app_port
    })
  }

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}