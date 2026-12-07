resource "aws_security_group" "alb" {
  name        = "${var.project}-alb-sg"
  description = "HTTP publico hacia el ALB"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP desde internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Salida hacia las tasks"
    from_port   = 0             # or var.container_port
    to_port     = 0             # or var.container_port to be more restrictive
    protocol    = "-1"          # tcp
    cidr_blocks = ["0.0.0.0/0"] #["10.0.1.0/24", "10.0.2.0/24"]
  }

  tags = { Name = "${var.project}-alb-sg"
    Project = var.project
  Environment = var.environment }
}

resource "aws_security_group" "ecs_tasks" {
  name        = "${var.project}-ecs-sg"
  description = "Trafico al contenedor solo desde el ALB"
  vpc_id      = var.vpc_id

  ingress {
    description     = "Puerto de la app desde el ALB"
    from_port       = var.container_port # from(desde)
    to_port         = var.container_port # to(hasta)
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "Salida via NAT/endpoints a ECR, CloudWatch y DynamoDB"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project}-ecs-sg"
    Project     = var.project
    Environment = var.environment
  }
}
