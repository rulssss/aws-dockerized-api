resource "aws_lb" "main" {
  name               = "${var.project}-alb-${var.environment}"
  load_balancer_type = "application"
  internal           = false #public, true = PRIVATE
  security_groups    = [var.aws_security_group_id_alb]
  subnets            = var.public_subnet_ids # there is one ALB in two public subnets
}

resource "aws_lb_target_group" "api" {
  name        = "${var.project}-tg-${var.environment}"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip" # obligatorio para Fargate (awsvpc)

  health_check {
    path                = var.health_check_path
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  deregistration_delay = 30 # breathe of death
}


resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }
}