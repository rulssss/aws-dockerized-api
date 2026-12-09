resource "aws_cloudwatch_log_group" "api" {
  name              = "/ecs/${var.project}-${var.app_name}-${var.environment}"
  retention_in_days = var.log_retention_days
}