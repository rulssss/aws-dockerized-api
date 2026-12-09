variable "project" {
  type = string
}
variable "environment" {
  type = string
}


variable "aws_security_group_id_alb" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)

}

variable "container_port" {
  type = string

}

variable "vpc_id" {
  type = string
}

variable "health_check_path" {
  type = string
}