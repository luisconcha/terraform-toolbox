locals {
  # identificação do projeto
  name_prefix = "${var.prefix}-${var.project_name}-${var.environment}"
  account_id  = data.aws_caller_identity.current.account_id

  # tags comuns
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.prefix
    ManagedBy   = "Terraform"
  }

  # configuração do armazenamento
  bronze_bucket_name = "${local.name_prefix}-bronze-${local.account_id}-${var.aws_region}"

  # Nomenclatura dos recursos ECS e Scheduler
  ecs_cluster_name     = "${local.name_prefix}-cluster"
  etl_task_family      = "${local.name_prefix}-etl"
  scheduler_group_name = "${local.name_prefix}-scheduler-group"

  # nomenclatura do Registry
  registry_name_prefix = "${var.prefix}-${var.project_name}"

  # imagens versionadas no ECR
  backend_image   = "${data.aws_ecr_repository.this["backend"].repository_url}:${var.backend_image_tag}"
  web_image       = "${data.aws_ecr_repository.this["web"].repository_url}:${var.web_image_tag}"
  migration_image = "${data.aws_ecr_repository.this["migration"].repository_url}:${var.migration_image_tag}"

  # correspondência entre ambientes Terraform e Backend
  app_env = {
    dev = "dev"
    hml = "test"
    prd = "prod"
  }[var.environment]

  # configurações compartilhadas do Backend
  backend_environment = {
    APP_TIMEZONE        = "America/Sao_Paulo"
    LOG_LEVEL           = "INFO"
    LOG_LOCAL_PATH      = "logs"
    LOG_ROTATION_TIME   = "00:00"
    LOG_ROTATION_SIZE   = "10 MB"
    LOG_RETENTION       = "5 days"
    LOG_COMPRESSION     = "zip"
    BCB_BASE_URL        = "https://api.bcb.gov.br"
    BCB_FORMAT          = "json"
    BCB_CONNECT_TIMEOUT = "10"
    BCB_READ_TIMEOUT    = "60"
    BCB_MAX_RETRIES     = "3"
    BCB_RETRY_BACKOFF   = "2"
    RAW_LOCAL_PATH      = "data/raw"
    ETL_HISTORY_YEARS   = "2"
    ETL_OVERLAP_DAYS    = "7"
    ETL_OVERLAP_MONTHS  = "3"
  }
}