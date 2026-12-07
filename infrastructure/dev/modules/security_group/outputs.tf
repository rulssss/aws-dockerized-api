output "aws_security_group_id_alb" {
  value = aws_security_group.alb.id
}

output "aws_security_group_id_ecs_task" {
  value = aws_security_group.ecs_tasks.id

}