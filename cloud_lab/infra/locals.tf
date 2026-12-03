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

  # configuração do storage
  bucket_name        = "${local.name_prefix}-${local.account_id}-${var.aws_region}"
  config_object_key  = "config/vars.env"
  config_source_file = "${path.root}/../config/vars.env"

  # configuração dos artefatos web
  web_source_dir    = "${path.root}/../web"
  web_object_prefix = "web/"
}