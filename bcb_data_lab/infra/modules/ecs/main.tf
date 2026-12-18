#--------------------------------------
# Configurações compartilhadas do Backend
#--------------------------------------
locals {
  backend_environment = merge(
    var.backend_environment,
    {
      APP_ENV              = var.app_env
      POSTGRES_HOST        = var.db_address
      POSTGRES_HOST_PORT   = tostring(var.db_port)
      POSTGRES_DB          = var.db_name
      POSTGRES_SSLMODE     = "verify-full"
      POSTGRES_SSLROOTCERT = "/app/certs/global-bundle.pem"
      LOG_FILE_ENABLED     = "false"
      RAW_STORAGE_TYPE     = "s3"
      RAW_S3_BUCKET        = var.bronze_bucket_name
    }
  )
}

#---------------------------------
# ECS Cluster
#---------------------------------
resource "aws_ecs_cluster" "main" {
  name = var.ecs_cluster_name

  setting {
    name  = "containerInsights"
    value = "disabled"
  }

  tags = {
    Name = var.ecs_cluster_name
  }
}

#--------------------------------------
# Migration Task Definition
#--------------------------------------
resource "aws_ecs_task_definition" "migration" {
  family                   = "${var.name_prefix}-migration"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = var.migration_execution_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([
    {
      name      = "migration"
      image     = var.migration_image
      essential = true

      environment = [
        {
          name  = "POSTGRES_HOST"
          value = var.db_address
        },
        {
          name  = "POSTGRES_HOST_PORT"
          value = tostring(var.db_port)
        },
        {
          name  = "POSTGRES_DB"
          value = var.db_name
        },
        {
          name  = "POSTGRES_SSLMODE"
          value = "verify-full"
        }
      ]

      secrets = [
        {
          name      = "POSTGRES_USER"
          valueFrom = "${var.db_master_secret_arn}:username::"
        },
        {
          name      = "POSTGRES_PASSWORD"
          valueFrom = "${var.db_master_secret_arn}:password::"
        },
        {
          name      = "POSTGRES_ETL_USER"
          valueFrom = "${var.etl_secret_arn}:username::"
        },
        {
          name      = "POSTGRES_ETL_PASSWORD"
          valueFrom = "${var.etl_secret_arn}:password::"
        },
        {
          name      = "POSTGRES_API_USER"
          valueFrom = "${var.api_secret_arn}:username::"
        },
        {
          name      = "POSTGRES_API_PASSWORD"
          valueFrom = "${var.api_secret_arn}:password::"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = var.log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "migration"
        }
      }
    }
  ])

  tags = {
    Name = "${var.name_prefix}-migration"
  }
}

#--------------------------------------
# ETL Task Definition
#--------------------------------------
resource "aws_ecs_task_definition" "etl" {
  family                   = var.etl_task_family
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "512"
  memory                   = "1024"
  execution_role_arn       = var.etl_execution_role_arn
  task_role_arn            = var.etl_task_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([
    {
      name      = "etl"
      image     = var.backend_image
      essential = true

      command = [
        "python",
        "etl.py",
        "--mode",
        "incremental"
      ]

      environment = [
        for name, value in local.backend_environment : {
          name  = name
          value = value
        }
      ]

      secrets = [
        {
          name      = "POSTGRES_SERVICE_USER"
          valueFrom = "${var.etl_secret_arn}:username::"
        },
        {
          name      = "POSTGRES_SERVICE_PASSWORD"
          valueFrom = "${var.etl_secret_arn}:password::"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = var.log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "etl"
        }
      }
    }
  ])

  tags = {
    Name = var.etl_task_family
  }
}

#--------------------------------------
# Web/API Task Definition
#--------------------------------------
resource "aws_ecs_task_definition" "web" {
  family                   = "${var.name_prefix}-web"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = var.web_execution_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([
    {
      name      = "api"
      image     = var.backend_image
      essential = true

      environment = [
        for name, value in local.backend_environment : {
          name  = name
          value = value
        }
      ]

      secrets = [
        {
          name      = "POSTGRES_SERVICE_USER"
          valueFrom = "${var.api_secret_arn}:username::"
        },
        {
          name      = "POSTGRES_SERVICE_PASSWORD"
          valueFrom = "${var.api_secret_arn}:password::"
        }
      ]

      healthCheck = {
        command = [
          "CMD-SHELL",
          "python -c \"from urllib.request import urlopen; urlopen('http://127.0.0.1:8000/api/health', timeout=5).close()\""
        ]

        interval    = 30
        timeout     = 6
        retries     = 3
        startPeriod = 30
      }

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = var.log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "api"
        }
      }
    },
    {
      name      = "web"
      image     = var.web_image
      essential = true

      portMappings = [
        {
          containerPort = 80
          protocol      = "tcp"
        }
      ]

      dependsOn = [
        {
          containerName = "api"
          condition     = "HEALTHY"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = var.log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "web"
        }
      }
    }
  ])

  tags = {
    Name = "${var.name_prefix}-web"
  }
}

#--------------------------------------
# ECS Service
#--------------------------------------
resource "aws_ecs_service" "web" {
  name            = "${var.name_prefix}-web"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.web.arn

  launch_type      = "FARGATE"
  platform_version = "1.4.0"
  desired_count    = var.web_desired_count

  health_check_grace_period_seconds = 60

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.web_security_group_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "web"
    container_port   = 80
  }

  tags = {
    Name = "${var.name_prefix}-web"
  }
}