#---------------------------
# rede
#---------------------------

module "network" {
  source = "../modules/network"

  name_prefix           = local.name_prefix
  vpc_cidr              = var.vpc_cidr
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  isolated_subnet_cidrs = var.isolated_subnet_cidrs
  availability_zones    = var.availability_zones
}

#---------------------------
# módulo de armazenamento
#---------------------------
module "storage" {
  source = "../modules/storage"

  bucket_name                       = local.bronze_bucket_name
  raw_retention_days                = var.raw_retention_days
  noncurrent_version_retention_days = var.noncurrent_version_retention_days
}

#---------------------------
# módulo de logs
#---------------------------
module "logging" {
  source = "../modules/logging"

  name_prefix       = local.name_prefix
  retention_in_days = var.log_retention_in_days
}

#---------------------------
# módulo de segurança
#---------------------------
module "security" {
  source = "../modules/security"

  name_prefix       = local.name_prefix
  vpc_id            = module.network.vpc_id
  allowed_ipv4_cidr = var.allowed_ipv4_cidr
}

#---------------------------
# módulo de banco de dados
#---------------------------
module "database" {
  source = "../modules/database"

  name_prefix                = local.name_prefix
  isolated_subnet_ids        = module.network.isolated_subnet_ids
  rds_security_group_id      = module.security.rds_security_group_id
  db_engine_version          = var.db_engine_version
  db_instance_class          = var.db_instance_class
  db_allocated_storage       = var.db_allocated_storage
  db_name                    = var.db_name
  db_master_username         = var.db_master_username
  db_backup_retention_period = var.db_backup_retention_period
}

#---------------------------
# módulo de segredos
#---------------------------
module "secrets" {
  source = "../modules/secrets"

  name_prefix        = local.name_prefix
  secret_name_suffix = var.secret_name_suffix
}

#--------------------------------------
# módulo IAM
#--------------------------------------
module "iam" {
  source = "../modules/iam"

  name_prefix          = local.name_prefix
  account_id           = local.account_id
  aws_region           = var.aws_region
  aws_partition        = data.aws_partition.current.partition
  api_secret_arn       = module.secrets.api_secret_arn
  etl_secret_arn       = module.secrets.etl_secret_arn
  db_master_secret_arn = module.database.db_master_secret_arn
  bronze_bucket_arn    = module.storage.bucket_arn
  ecs_cluster_name     = local.ecs_cluster_name
  etl_task_family      = local.etl_task_family
  scheduler_group_name = local.scheduler_group_name
}

#--------------------------------------
# módulo de Application Load Balancer
#--------------------------------------
module "alb" {
  source = "../modules/alb"

  name_prefix           = local.name_prefix
  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id
  alb_http_port         = var.alb_http_port
  alb_https_port        = var.alb_https_port
  certificate_arn       = module.acm.certificate_arn
  container_port        = var.container_port
  health_check_path     = var.health_check_path
}

#------------------------------------
# Web Application Firewall
#------------------------------------
module "waf" {
  source = "../modules/waf"

  name_prefix = local.name_prefix
  alb_arn     = module.alb.alb_arn
  rate_limit  = var.waf_rate_limit
}

#--------------------------------------
# módulo ECS
#--------------------------------------
module "ecs" {
  source = "../modules/ecs"

  # identificação
  name_prefix      = local.name_prefix
  aws_region       = var.aws_region
  ecs_cluster_name = local.ecs_cluster_name
  etl_task_family  = local.etl_task_family

  # imagens
  backend_image   = local.backend_image
  web_image       = local.web_image
  migration_image = local.migration_image

  # configurações do Backend
  app_env             = local.app_env
  backend_environment = local.backend_environment

  # IAM
  web_execution_role_arn       = module.iam.web_execution_role_arn
  etl_execution_role_arn       = module.iam.etl_execution_role_arn
  etl_task_role_arn            = module.iam.etl_task_role_arn
  migration_execution_role_arn = module.iam.migration_execution_role_arn

  # postgreSQL
  db_address = module.database.db_address
  db_port    = module.database.db_port
  db_name    = module.database.db_name

  # Secrets Manager
  db_master_secret_arn = module.database.db_master_secret_arn
  etl_secret_arn       = module.secrets.etl_secret_arn
  api_secret_arn       = module.secrets.api_secret_arn

  # Bronze
  bronze_bucket_name = module.storage.bucket_name

  # CloudWatch Logs
  log_group_name = module.logging.log_group_name

  # Rede e segurança
  private_subnet_ids    = module.network.private_subnet_ids
  web_security_group_id = module.security.web_security_group_id

  # Application Load Balancer
  target_group_arn = module.alb.target_group_arn

  # ECS Service
  web_desired_count = var.web_desired_count

  depends_on = [
    module.network,
    module.security,
    module.iam
  ]
}

#--------------------------------------
# módulo de Scheduler
#--------------------------------------
module "scheduler" {
  source = "../modules/scheduler"

  name_prefix             = local.name_prefix
  scheduler_group_name    = local.scheduler_group_name
  scheduler_role_arn      = module.iam.scheduler_role_arn
  ecs_cluster_arn         = module.ecs.cluster_arn
  etl_task_definition_arn = module.ecs.etl_task_definition_arn
  private_subnet_ids      = module.network.private_subnet_ids
  etl_security_group_id   = module.security.etl_security_group_id
  schedule_expression     = var.schedule_expression
  schedule_timezone       = var.schedule_timezone
  schedule_enabled        = var.schedule_enabled

  depends_on = [module.iam]
}

#----------------------------------
# Certificado TLS
#----------------------------------
module "acm" {
  source = "../modules/acm"

  name_prefix = local.name_prefix
  domain_name = var.domain_name
}