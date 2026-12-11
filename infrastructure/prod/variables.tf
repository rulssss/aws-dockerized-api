#region
variable "region" {
  default = "sa-east-1"
}

#project
variable "project" {
  default = "rulss"
}

#environment
variable "environment" {
  default = "prod"
}

#vpc_cdir
variable "vpc_cidr" {
  default = "10.0.0.0/16"
}

#subents
variable "public_subnet_1" {
  default = "10.0.1.0/24"
}

variable "public_subnet_2" {
  default = "10.0.2.0/24"
}

variable "private_subnet_1" {
  default = "10.0.3.0/24"
}

variable "private_subnet_2" {
  default = "10.0.4.0/24"
}

#hardcoded to analyze with cloudcosttree
variable "availability_zones" {
  type    = list(string)
  default = ["sa-east-1a", "sa-east-1b"]

}

#sg app port
variable "container_port" {
  description = "App port(PORT en index.js / EXPOSE en Dockerfile)"
  type        = number
  default     = 3000
}
#ECR app name
variable "app_name" {
  description = "Nombre de la app (repo ECR, contenedor, log group)"
  type        = string
  default     = "dockerized-api"
}

#dynamodb
variable "dynamodb_table_name" {
  description = "WAIT: index.js has it like \"tasks\""
  type        = string
  default     = "tasks"
}
#cloudwatch
variable "log_retention_days" {
  type    = number
  default = 7

  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365], var.log_retention_days)
    error_message = "Valor no permitido por CloudWatch."
  }
}

variable "health_check_path" {
  type    = string
  default = "/health"
}

variable "task_cpu" {
  description = "CPU de la task Fargate (256 = 0.25 vCPU)"
  type        = number
  default     = 256
}

variable "task_memory" {
  description = "Memoria de la task en MiB"
  type        = number
  default     = 512
}

variable "cpu_architecture" {
  description = "X86_64 o ARM64, tiene que coincidir con el build de Docker"
  type        = string
  default     = "X86_64"

  validation {
    condition     = contains(["X86_64", "ARM64"], var.cpu_architecture)
    error_message = "cpu_architecture debe ser X86_64 o ARM64."
  }
}

variable "image_tag" {
  description = "Tag de la imagen en ECR a desplegar"
  type        = string
  default     = "v1"
}

variable "desired_count" {
  description = "Cantidad de tasks (0 = apagado, sin costo de cómputo)"
  type        = number
  default     = 1
}

variable "nat_gateway_per_az" {
  type    = bool
  default = true
}

variable "alert_email" {
  default = "marianopicco83@gmail.com"
}
variable "ci_user_name" {
  description = "iam role to deploy girhub actions"
  default     = "github-actions-deployer"
}