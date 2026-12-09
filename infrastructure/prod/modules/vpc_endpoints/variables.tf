variable "vpc_id" {
  type = string
}

variable "region" {
  type = string
}

variable "project" {
  type = string
}

variable "private_route_table_id" {
  type = list(string)
}
variable "environment" {
  type = string
}
