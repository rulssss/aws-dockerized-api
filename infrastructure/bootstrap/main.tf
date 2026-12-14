provider "aws" {
  region = "sa-east-1"
}

resource "aws_s3_bucket" "tf_state" {
  bucket = "rulss-terraform-state"

  tags = {
    Name = "terraform-state"
    Environmetn = "shared"
    ManagedBy = "terraform"
  }

  lifecycle {
    prevent_destroy = false # this should be in true like a security method but not now in the practice 
  }
}

resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_dynamodb_table" "tf_lock" {
  name         = "terraform-lock"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}