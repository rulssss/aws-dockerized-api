# output "aws_lb_listener_http" {
#   value = aws_lb_listener.http
# }
output "aws_lb_target_group_lb" {
  value = aws_lb_target_group.api.arn
}

output "alb_arn_suffix" {
  value = aws_lb.main.arn
}

output "target_group_arn_suffix" {
  value = aws_lb_target_group.api.arn
}