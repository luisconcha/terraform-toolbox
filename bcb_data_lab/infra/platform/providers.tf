provider "aws" {
  region = var.aws_region

  # tags padrão dos recursos
  default_tags {
    tags = local.common_tags
  }
}