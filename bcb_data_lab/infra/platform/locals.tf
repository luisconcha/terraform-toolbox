locals {
  # identificação do projeto
  name_prefix = "${var.prefix}-${var.project_name}-${var.environment}"

  # tags comuns
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.prefix
    ManagedBy   = "Terraform"
  }
}