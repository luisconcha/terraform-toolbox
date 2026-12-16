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
}