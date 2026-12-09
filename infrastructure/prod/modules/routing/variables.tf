variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "project" {
  type = string
}
variable "environment" {
  type = string
}

    
variable "nat_gateway_per_az" {
  type = bool
  
}