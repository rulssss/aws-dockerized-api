resource "aws_dynamodb_table" "tasks" {
  name         = "${var.project}-${var.dynamodb_table_name}-${var.environment}"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }


}