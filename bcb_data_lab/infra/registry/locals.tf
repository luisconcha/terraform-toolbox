locals {
  # identificação do projeto
  name_prefix = "${var.prefix}-${var.project_name}"

  # tags comuns
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.prefix
    ManagedBy   = "Terraform"
  }

  # componentes com imagens próprias
  repositories = toset([
    "web",
    "backend",
    "migration"
  ])
}