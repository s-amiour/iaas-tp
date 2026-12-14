variable "project" {
  type = string
}

variable "frontend_subnet" {
  type = string
}

variable "backend_subnet" {
  type = string
}

variable "labels" {
  description = "Labels applied to every network"
  type        = map(string)
}