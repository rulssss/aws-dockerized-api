variable "project" {
  type = string
}

variable "dynamodb_table_arn" {
  type = string
}
variable "environment" {
  type = string
}

variable "ci_user_name" {
  type = string
}

variable "ecr_repository_arn" {
  type = string
}

variable "ecs_service_arn" {
  type = string
}