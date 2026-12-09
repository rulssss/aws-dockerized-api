resource "aws_vpc_endpoint" "dynamodb" {
  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.region}.dynamodb"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [var.private_route_table_id]

  tags = { Name = "${var.project}-vpce-dynamodb"
    Project = var.project
  Environment = var.environment }
}

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [var.private_route_table_id]

  tags = { Name = "${var.project}-vpce-s3"
    Project = var.project
  Environment = var.environment }
}

# EXPLICACION DEL FUNCIONAMIENTO DE ENDPOINTS:

# Algo en Private subnet 1 o Private subnet 2 quiere hablar con DynamoDB o S3.

#Consulta su tabla de rutas (Route Table Private).

#Si no hay endpoint, la única ruta que coincide es 0.0.0.0/0 → NAT Gateway.

#Entonces el paquete va desde la Route Table Private 
#hacia el NAT Gateway (en Public subnet 1), de ahí sale por el
# IGW a internet, y llega a la IP pública de S3 o DynamoDB.