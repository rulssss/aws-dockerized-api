provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
      ManagedBy   = "terraform"
      Environment = var.environment
    }
  }
}

module "vpc" {
  source      = "./modules/vpc"
  cidr_block  = var.vpc_cidr
  project     = var.project
  environment = var.environment
}

module "subnets" {
  #defaults
  source             = "./modules/subnets"
  project            = var.project
  environment        = var.environment
  availability_zones = var.availability_zones
  public_subnet_1    = var.public_subnet_1
  public_subnet_2    = var.public_subnet_2
  private_subnet_1   = var.private_subnet_1
  private_subnet_2   = var.private_subnet_2

  #outputs 
  vpc_id = module.vpc.vpc_id
}

module "routing" {
  #defaults
  source             = "./modules/routing"
  vpc_id             = module.vpc.vpc_id
  project            = var.project
  environment        = var.environment
  nat_gateway_per_az = var.nat_gateway_per_az

  #outputs 
  public_subnet_ids  = module.subnets.public_subnet_ids
  private_subnet_ids = module.subnets.private_subnet_ids
}

module "vpc_endpoints" {
  #defaults
  source      = "./modules/vpc_endpoints"
  vpc_id      = module.vpc.vpc_id
  region      = var.region
  project     = var.project
  environment = var.environment

  #outputs 
  private_route_table_id = module.routing.private_route_table_id
}

module "security_group" {
  source         = "./modules/security_group"
  vpc_id         = module.vpc.vpc_id
  project        = var.project
  environment    = var.environment
  container_port = var.container_port
}

module "iam" {
  #defaults
  source       = "./modules/iam"
  project      = var.project
  environment  = var.environment
  ci_user_name = var.ci_user_name

  #outputs 
  dynamodb_table_arn = module.dynamo_db.table_arn
  ecr_repository_arn = module.ecr.ecr_repository_arn
  ecs_service_arn    = module.ecs.ecs_service_name
}

module "ecr" {
  source      = "./modules/ecr"
  project     = var.project
  environment = var.environment
  app_name    = var.app_name
}

module "dynamo_db" {
  source              = "./modules/dynamo_db"
  project             = var.project
  environment         = var.environment
  dynamodb_table_name = var.dynamodb_table_name
}

module "cloudwatch" {
  source             = "./modules/cloudwatch"
  project            = var.project
  environment        = var.environment
  app_name           = var.app_name
  log_retention_days = var.log_retention_days
}

module "alb" {
  #defaults 
  source            = "./modules/alb"
  project           = var.project
  environment       = var.environment
  vpc_id            = module.vpc.vpc_id
  container_port    = var.container_port
  health_check_path = var.health_check_path

  #outputs 
  public_subnet_ids         = module.subnets.public_subnet_ids
  aws_security_group_id_alb = module.security_group.aws_security_group_id_alb
}


module "ecs" {
  #default variables
  source           = "./modules/ecs"
  project          = var.project
  app_name         = var.app_name
  task_cpu         = var.task_cpu
  task_memory      = var.task_memory
  cpu_architecture = var.cpu_architecture
  image_tag        = var.image_tag
  container_port   = var.container_port
  region           = var.region
  desired_count    = var.desired_count
  environment      = var.environment

  #outputs  
  dynamodb_table_name            = module.dynamo_db.table_name
  iam_role_execution_arn         = module.iam.iam_role_execution_arn
  iam_task_role_arn              = module.iam.iam_task_role_arn
  aws_ecr_repository_url         = module.ecr.aws_ecr_repository_url
  aws_cloudwatch_log_group_name  = module.cloudwatch.aws_cloudwatch_log_group_name
  private_subnet_ids             = module.subnets.private_subnet_ids
  aws_security_group_id_ecs_task = module.security_group.aws_security_group_id_ecs_task
  aws_lb_target_group_lb         = module.alb.aws_lb_target_group_lb
  depends_on                     = [module.alb, module.routing] # it needs to be created before ecs

}

module "monitoring" {
  #defaults
  source      = "./modules/monitoring"
  environment = var.environment
  region      = var.region
  alert_email = var.alert_email
  project     = var.project

  #outputs 
  alb_arn_suffix          = module.alb.alb_arn_suffix
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  ecs_cluster_name        = module.ecs.ecs_cluster_name
  ecs_service_name        = module.ecs.ecs_service_name

}