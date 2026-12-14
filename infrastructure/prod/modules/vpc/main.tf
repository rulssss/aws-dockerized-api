resource "aws_vpc" "main" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = true # necesario para VPC endpoints con private DNS

  tags = {
    Name        = "${var.project}-vpc-${var.environment}"
    Project     = "${var.project}"
    Environment = var.environment
  }

}