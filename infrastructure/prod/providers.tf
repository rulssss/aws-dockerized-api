terraform {
  required_version = ">= 1.6.0"

  backend "s3" {
    bucket         = "rulss-terraform-state"
    key            = "dockerized-api/prod/terraform.tfstate"
    region         = "sa-east-1"
    dynamodb_table = "terraform-lock"
    encrypt        = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}