# identificação da conta AWS
data "aws_caller_identity" "current" {}

# partição AWS
data "aws_partition" "current" {}

# repositórios de imagens no ECR
data "aws_ecr_repository" "this" {
  for_each = toset(["backend", "web", "migration"])

  name = "${local.registry_name_prefix}-${each.key}"
}