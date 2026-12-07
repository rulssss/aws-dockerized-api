output "private_route_table_id" {
  value = aws_route_table.private.id
}

output "aws_route_private_internet" {
  value = aws_route.private_internet
}