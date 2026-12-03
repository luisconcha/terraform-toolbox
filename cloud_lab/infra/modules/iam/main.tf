# trust policy compartilhada pelas roles do ECS
data "aws_iam_policy_document" "ecs_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# execution role do ECS
resource "aws_iam_role" "ecs_execution" {
  name               = "${var.name_prefix}-ecs-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json

  tags = {
    Name = "${var.name_prefix}-ecs-execution-role"
  }
}

# política gerenciada pela AWS
resource "aws_iam_role_policy_attachment" "ecs_execution" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}


# permissões granulares de leitura da configuração
data "aws_iam_policy_document" "s3_config" {
  statement {
    sid       = "GetConfigBucketLocation"
    effect    = "Allow"
    actions   = ["s3:GetBucketLocation"]
    resources = [var.bucket_arn]
  }

  statement {
    sid       = "ReadConfigObject"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = [var.object_arn]
  }
}

# política personalizada de leitura da configuração
resource "aws_iam_policy" "s3_config" {
  name        = "${var.name_prefix}-s3-config-policy"
  description = "Permite a leitura da configuracao da aplicacao no S3."
  policy      = data.aws_iam_policy_document.s3_config.json
}

# associação da política de configuração à Execution Role
resource "aws_iam_role_policy_attachment" "s3_config" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = aws_iam_policy.s3_config.arn
}

# task role do ECS
resource "aws_iam_role" "ecs_task" {
  name               = "${var.name_prefix}-ecs-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_assume_role.json

  tags = {
    Name = "${var.name_prefix}-ecs-task-role"
  }
}

# permissões granulares de leitura da aplicação web
data "aws_iam_policy_document" "s3_web" {
  statement {
    sid       = "ListWebObjects"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [var.bucket_arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${var.web_object_prefix}*"]
    }
  }

  statement {
    sid       = "ReadWebObjects"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${var.bucket_arn}/${var.web_object_prefix}*"]
  }
}

# política personalizada de leitura da aplicação web
resource "aws_iam_policy" "s3_web" {
  name        = "${var.name_prefix}-s3-web-policy"
  description = "Permite a leitura dos arquivos da aplicacao web no S3"
  policy      = data.aws_iam_policy_document.s3_web.json

  lifecycle {
    precondition {
      condition = can(
        regex("^[a-zA-Z0-9_-]+(/[a-zA-Z0-9_-]+)*/$", var.web_object_prefix)
      )
      error_message = "Use apenas letras, números, hífens, underscores e barras no prefixo web (ex: 'web/' ou 'app/web/')"
    }
  }
}

# associação da política web à Task Role
resource "aws_iam_role_policy_attachment" "s3_web" {
  role       = aws_iam_role.ecs_task.name
  policy_arn = aws_iam_policy.s3_web.arn
}