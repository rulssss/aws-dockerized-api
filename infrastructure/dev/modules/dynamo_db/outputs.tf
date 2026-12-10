output "table_arn" {
  value = aws_dynamodb_table.tasks.arn
}

output "table_name" {
  value = aws_dynamodb_table.tasks.name # real table name, e.g. rulss-tasks-dev
}