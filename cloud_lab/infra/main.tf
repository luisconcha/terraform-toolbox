#---------------------------
# infraestrutura de rede
#---------------------------
module "network" {
  source = "./modules/network"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  public_subnet_cidrs = var.public_subnet_cidrs

  availability_zones = slice(
    data.aws_availability_zones.available.names,
    0,
    length(var.public_subnet_cidrs)
  )
}

#----------------------------------
# segurança e controle de acesso
#----------------------------------
module "security" {
  source = "./modules/security"

  name_prefix          = local.name_prefix
  vpc_id               = module.network.vpc_id
  alb_port             = var.alb_port
  container_port       = var.container_port
  allowed_ingress_cidr = var.allowed_ingress_cidr
}

#---------------------------------------------------
# armazenamento da configuração e dos artefatos web
#---------------------------------------------------
module "storage" {
  source = "./modules/storage"

  bucket_name        = local.bucket_name
  config_object_key  = local.config_object_key
  config_source_file = local.config_source_file

  web_source_dir    = local.web_source_dir
  web_object_prefix = local.web_object_prefix
}

#---------------------------------------------------
# identidade e permissões de acesso
#---------------------------------------------------
module "iam" {
  source = "./modules/iam"

  name_prefix       = local.name_prefix
  bucket_arn        = module.storage.bucket_arn
  object_arn        = module.storage.object_arn
  web_object_prefix = module.storage.web_object_prefix
}

#---------------------------------------------------
# centralização dos logs da aplicação
#---------------------------------------------------
module "logging" {
  source = "./modules/logging"

  name_prefix       = local.name_prefix
  retention_in_days = var.log_retention_in_days
}

#---------------------------------------------------
# balanceamento de carga da aplicação
#---------------------------------------------------
module "alb" {
  source = "./modules/alb"

  name_prefix           = local.name_prefix
  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id
  alb_port              = var.alb_port
  container_port        = var.container_port
  health_check_path     = var.health_check_path
}

#---------------------------------------------------
# execução da aplicação em ECS Fargate
#---------------------------------------------------
module "ecs" {
  source = "./modules/ecs"

  name_prefix = local.name_prefix
  aws_region  = var.aws_region

  public_subnet_ids     = module.network.public_subnet_ids
  ecs_security_group_id = module.security.ecs_security_group_id

  execution_role_arn = module.iam.execution_role_arn
  task_role_arn      = module.iam.task_role_arn

  config_object_arn = module.storage.object_arn
  bucket_name       = module.storage.bucket_name
  web_object_prefix = module.storage.web_object_prefix
  web_content_hash  = module.storage.web_content_hash

  log_group_name   = module.logging.log_group_name
  target_group_arn = module.alb.target_group_arn

  init_container_image = var.init_container_image
  container_name       = var.container_name
  container_image      = var.container_image
  container_port       = var.container_port

  task_cpu      = var.task_cpu
  task_memory   = var.task_memory
  desired_count = var.desired_count
}