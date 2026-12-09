output "private_route_table_id" {
  value = aws_route_table.private[*].id # we used here * because the block doesn't have count
}
