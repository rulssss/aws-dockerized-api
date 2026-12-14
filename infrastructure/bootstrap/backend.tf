# The Chicken-and-Egg Problem with Terraform Remote State

# When bootstrapping a remote state backend in AWS S3, Terraform cannot 
# store its state inside a bucket that does not exist yet. During terraform 
# init, Terraform initializes the backend "s3" block before evaluating or
# creating any resources (so depends_on will not bypass this check).

# Direct solution: Keep the remote backend "s3" block commented out or 
# omitted during the first terraform apply of your bootstrap configuration 
# so the S3 bucket is created using a local state file, then uncomment the 
# backend block and migrate the state using """terraform init -migrate-state"""
# (or pass -backend-config / separate backend configuration files if you 
# want to automate it).


terraform {
  backend "s3" {
    bucket         = "rulss-terraform-state"
    key            = "bootstrap/terraform.tfstate"
    region         = "sa-east-1"
    # deprecated parameter: dynamodb_table = "terraform-lock" # solo si usás lock con DynamoDB
    use_lockfile = true 
    encrypt        = true
  }
}