locals {
  # tags comuns
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.prefix
    ManagedBy   = "Terraform"
  }
}