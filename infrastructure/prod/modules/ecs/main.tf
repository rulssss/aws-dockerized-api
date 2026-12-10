resource "aws_ecs_cluster" "main" {
  name = "${var.project}-cluster-${var.environment}"

  setting {
    name  = "containerInsights"
    value = "disabled" # extra cost, is for cloudwatch logs, states: disabled/enabled/enhancesd(granular logs) 
  }
}

resource "aws_ecs_task_definition" "api" {
  family                   = "${var.project}-${var.app_name}-${var.environment}"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.task_cpu
  memory                   = var.task_memory
  execution_role_arn       = var.iam_role_execution_arn
  task_role_arn            = var.iam_task_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = var.cpu_architecture
  }

  container_definitions = jsonencode([
    {
      name      = var.app_name
      image     = "${var.aws_ecr_repository_url}:${var.image_tag}"
      essential = true # if the task got an error, the task is stopped or replaced

      portMappings = [{
        containerPort = var.container_port
        protocol      = "tcp"
      }]

      environment = [
        { name = "PORT", value = tostring(var.container_port) },
        { name = "AWS_REGION", value = var.region },
        { name = "TABLE_NAME", value = var.dynamodb_table_name },
      ]

      logConfiguration = {
        logDriver = "awslogs" #native driver
        options = {
          awslogs-group         = var.aws_cloudwatch_log_group_name
          awslogs-region        = var.region
          awslogs-stream-prefix = "api-${var.app_name}"
        }
      }
    }
  ])
}

resource "aws_ecs_service" "api" {
  name            = "${var.project}-${var.app_name}"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.api.arn
  desired_count   = var.desired_count #number of tasks running in parallels
  launch_type     = "FARGATE"

  health_check_grace_period_seconds = 30

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.aws_security_group_id_ecs_task]
    assign_public_ip = false # sale a internet por el NAT
  }

  load_balancer {
    target_group_arn = var.aws_lb_target_group_lb
    container_name   = var.app_name
    container_port   = var.container_port
  }

  deployment_circuit_breaker {
    enable   = true # abort the task if it fails.
    rollback = true #get back to the last stable version
  }

  # The CD pipeline updates the image (new task definition revision).
  # Terraform ignores that change so an apply never reverts a deployment.
  lifecycle {
    ignore_changes = [task_definition]
  }

}