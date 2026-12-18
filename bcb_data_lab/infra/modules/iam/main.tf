#--------------------------------------
# Web Execution Role
#--------------------------------------
resource "aws_iam_role" "web_execution" {
  name = "${var.name_prefix}-web-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }

      Action = "sts:AssumeRole"

      Condition = {
        StringEquals = {
          "aws:SourceAccount" = var.account_id
        }

        ArnLike = {
          "aws:SourceArn" = "arn:${var.aws_partition}:ecs:${var.aws_region}:${var.account_id}:*"
        }
      }
    }]
  })

  tags = {
    Name = "${var.name_prefix}-web-execution-role"
  }
}

resource "aws_iam_role_policy_attachment" "web_execution" {
  role       = aws_iam_role.web_execution.name
  policy_arn = "arn:${var.aws_partition}:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "web_execution" {
  name = "${var.name_prefix}-web-secrets-policy"
  role = aws_iam_role.web_execution.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = var.api_secret_arn
    }]
  })
}

#--------------------------------------
# ETL Execution Role
#--------------------------------------
resource "aws_iam_role" "etl_execution" {
  name = "${var.name_prefix}-etl-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }

      Action = "sts:AssumeRole"

      Condition = {
        StringEquals = {
          "aws:SourceAccount" = var.account_id
        }

        ArnLike = {
          "aws:SourceArn" = "arn:${var.aws_partition}:ecs:${var.aws_region}:${var.account_id}:*"
        }
      }
    }]
  })

  tags = {
    Name = "${var.name_prefix}-etl-execution-role"
  }
}

resource "aws_iam_role_policy_attachment" "etl_execution" {
  role       = aws_iam_role.etl_execution.name
  policy_arn = "arn:${var.aws_partition}:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "etl_execution" {
  name = "${var.name_prefix}-etl-secrets-policy"
  role = aws_iam_role.etl_execution.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = var.etl_secret_arn
    }]
  })
}

#--------------------------------------
# Migration Execution Role
#--------------------------------------
resource "aws_iam_role" "migration_execution" {
  name = "${var.name_prefix}-migration-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }

      Action = "sts:AssumeRole"

      Condition = {
        StringEquals = {
          "aws:SourceAccount" = var.account_id
        }

        ArnLike = {
          "aws:SourceArn" = "arn:${var.aws_partition}:ecs:${var.aws_region}:${var.account_id}:*"
        }
      }
    }]
  })

  tags = {
    Name = "${var.name_prefix}-migration-execution-role"
  }
}

resource "aws_iam_role_policy_attachment" "migration_execution" {
  role       = aws_iam_role.migration_execution.name
  policy_arn = "arn:${var.aws_partition}:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "migration_execution" {
  name = "${var.name_prefix}-migration-secrets-policy"
  role = aws_iam_role.migration_execution.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"
      Action = "secretsmanager:GetSecretValue"

      Resource = [
        var.db_master_secret_arn,
        var.etl_secret_arn,
        var.api_secret_arn
      ]
    }]
  })
}

#--------------------------------------
# ETL Task Role
#--------------------------------------
resource "aws_iam_role" "etl_task" {
  name = "${var.name_prefix}-etl-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "ecs-tasks.amazonaws.com"
      }

      Action = "sts:AssumeRole"

      Condition = {
        StringEquals = {
          "aws:SourceAccount" = var.account_id
        }

        ArnLike = {
          "aws:SourceArn" = "arn:${var.aws_partition}:ecs:${var.aws_region}:${var.account_id}:*"
        }
      }
    }]
  })

  tags = {
    Name = "${var.name_prefix}-etl-task-role"
  }
}

resource "aws_iam_role_policy" "etl_task" {
  name = "${var.name_prefix}-etl-bronze-policy"
  role = aws_iam_role.etl_task.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "s3:PutObject",
        "s3:GetObject"
      ]

      Resource = "${var.bronze_bucket_arn}/data/raw/sgs/*"
    }]
  })
}

#--------------------------------------
# Scheduler Role
#--------------------------------------
resource "aws_iam_role" "scheduler" {
  name = "${var.name_prefix}-scheduler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Service = "scheduler.amazonaws.com"
      }

      Action = "sts:AssumeRole"

      Condition = {
        StringEquals = {
          "aws:SourceAccount" = var.account_id
        }

        ArnEquals = {
          "aws:SourceArn" = "arn:${var.aws_partition}:scheduler:${var.aws_region}:${var.account_id}:schedule-group/${var.scheduler_group_name}"
        }
      }
    }]
  })

  tags = {
    Name = "${var.name_prefix}-scheduler-role"
  }
}

resource "aws_iam_role_policy" "scheduler" {
  name = "${var.name_prefix}-scheduler-ecs-policy"
  role = aws_iam_role.scheduler.name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecs:RunTask"
        Resource = "arn:${var.aws_partition}:ecs:${var.aws_region}:${var.account_id}:task-definition/${var.etl_task_family}:*"

        Condition = {
          ArnEquals = {
            "ecs:cluster" = "arn:${var.aws_partition}:ecs:${var.aws_region}:${var.account_id}:cluster/${var.ecs_cluster_name}"
          }
        }
      },
      {
        Effect = "Allow"
        Action = "iam:PassRole"

        Resource = [
          aws_iam_role.etl_execution.arn,
          aws_iam_role.etl_task.arn
        ]

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ecs-tasks.amazonaws.com"
          }
        }
      }
    ]
  })
}