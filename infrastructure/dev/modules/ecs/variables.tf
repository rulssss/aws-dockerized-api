variable "project" {
  type = string
}

variable "app_name" {
  type = string
}


variable "task_cpu" {
  type = string
}

variable "task_memory" {
  type = string
}

variable "cpu_architecture" {
  type = string
}

variable "image_tag" {
  type = string

}

variable "aws_ecr_repository_url" {
  type = string

}
variable "container_port" {
  type = string
}

variable "region" {
  type = string
}

variable "aws_cloudwatch_log_group_name" {
  type = string
}
variable "desired_count" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)

}

variable "aws_security_group_id_ecs_task" {
  type = string
}

variable "aws_lb_listener_http" {
  type = string

}

variable "aws_route_private_internet" {
  type = string
}

variable "iam_task_role_arn" {
  type = string

}

variable "iam_role_execution_arn" {
  type = string
}

variable "aws_lb_target_group_lb" {
  type = string
}