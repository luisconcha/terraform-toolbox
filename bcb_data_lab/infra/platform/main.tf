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
  alb_port              = var.alb_port
  container_port        = var.container_port
  health_check_path     = var.health_check_path
}