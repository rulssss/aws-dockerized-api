# IGW

resource "aws_internet_gateway" "igw" {
  vpc_id = var.vpc_id

  tags = {
    Name        = "${var.project}-igw"
    Project     = var.project
    ManagedBy   = "terraform"
    Environment = var.environment
  }
}

# Public route table

resource "aws_route_table" "public" {
  vpc_id = var.vpc_id

  tags = {
    Name        = "${var.project}-rt-public"
    Project     = var.project
    Type        = "public"
    ManagedBy   = "terraform"
    Environment = var.environment
  }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id

}

# Private route table

resource "aws_route_table" "private" {
  vpc_id = var.vpc_id

  tags = {
    Name        = "${var.project}-rt-private"
    Project     = var.project
    Type        = "private"
    ManagedBy   = "terraform"
    Environment = var.environment
  }
}


resource "aws_route" "private_internet" {
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main.id
}

# Association public

resource "aws_route_table_association" "public_1" {
  subnet_id      = var.public_subnet_ids[0]
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_2" {
  subnet_id      = var.public_subnet_ids[1]
  route_table_id = aws_route_table.public.id
}

# Association private

resource "aws_route_table_association" "private_1" {
  subnet_id      = var.private_subnet_ids[0]
  route_table_id = aws_route_table.private.id
}

resource "aws_route_table_association" "private_2" {
  subnet_id      = var.private_subnet_ids[1]
  route_table_id = aws_route_table.private.id
}

# Allocate a VPC Elastic IP; it is associated with the NAT gateway below
# through its allocation_id, rather than with a subnet directly.
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name        = "${var.project}-eip-nat"
    Project     = var.project
    ManagedBy   = "terraform"
    Environment = var.environment
  }
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = var.public_subnet_ids[0]

  tags = { Name = "${var.project}-nat"
    Project     = var.project
    Environment = var.environment
  }

  depends_on = [aws_internet_gateway.igw] #allow instances in the private subnets go out to internet without traffic entrance
}
