variable "availability_zones" {
  type = list(string)
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_1" {
  type = string
}

variable "public_subnet_2" {
  type = string
}

variable "private_subnet_1" {
  type = string
}

variable "private_subnet_2" {
  type = string
}

variable "project" {
  type = string
}
variable "environment" {
  type = string
}
