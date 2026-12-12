terraform {
  backend "s3" {
    bucket         = "rulss-terraform-state"
    key            = "bootstrap/terraform.tfstate"
    region         = "sa-east-1"
    dynamodb_table = "terraform-lock" # solo si usás lock con DynamoDB
    encrypt        = true
  }
}