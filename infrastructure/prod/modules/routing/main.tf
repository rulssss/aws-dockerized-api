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
  count  = length(var.private_subnet_ids) # as many tables as private subnets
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
  count                  = length(var.private_subnet_ids)                                    # one route per private table
  route_table_id         = aws_route_table.private[count.index].id                           # table this route is added to 
  destination_cidr_block = "0.0.0.0/0"                                                       # any destination
  nat_gateway_id         = aws_nat_gateway.main[var.nat_gateway_per_az ? count.index : 0].id # its own NAT (prod) or the single NAT (dev)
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

# resource "aws_route_table_association" "private_1" {
#   subnet_id      = var.private_subnet_ids[0]
#   route_table_id = aws_route_table.private.id
# }

# resource "aws_route_table_association" "private_2" {
#   subnet_id      = var.private_subnet_ids[1]
#   route_table_id = aws_route_table.private.id
# }

# Allocate a VPC Elastic IP; it is associated with the NAT gateway below
# through its allocation_id, rather than with a subnet directly.
resource "aws_eip" "nat" {
  domain = "vpc"
  count  = var.nat_gateway_per_az ? 2 : 1 # change 3 to length(var.public_subnet_ids) lenght of public subnets

  tags = {
    Name        = "${var.project}-eip-nat"
    Project     = var.project
    ManagedBy   = "terraform"
    Environment = var.environment
  }
}

resource "aws_nat_gateway" "main" {
  count         = var.nat_gateway_per_az ? 2 : 1 # change 2 to length(var.public_subnet_ids)
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = var.public_subnet_ids[count.index]

  tags = { Name = "${var.project}-nat-${count.index + 1}"
    Project     = var.project
    Environment = var.environment
  }

  depends_on = [aws_internet_gateway.igw] #allow instances in the private subnets go out to internet without traffic entrance
}
