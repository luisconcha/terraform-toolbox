locals {
  init_container_name = "web-init"
  web_volume_name     = "web-content"
  web_mount_path      = "/web"
  nginx_mount_path    = "/usr/share/nginx/html"

  web_s3_uri = "s3://${var.bucket_name}/${var.web_object_prefix}"
}

#--------------------------------
# cluster ECS
#--------------------------------
resource "aws_ecs_cluster" "main" {
  name = "${var.name_prefix}-cluster"

  tags = {
    Name = "${var.name_prefix}-cluster"
  }
}

#---------------------------------
# definição da tarefa Fargate
#---------------------------------
resource "aws_ecs_task_definition" "main" {
  family                   = "${var.name_prefix}-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"

  cpu    = tostring(var.task_cpu)
  memory = tostring(var.task_memory)

  execution_role_arn = var.execution_role_arn
  task_role_arn      = var.task_role_arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  # volume compartilhado entre os containers
  volume {
    name = local.web_volume_name
  }

  container_definitions = jsonencode([
    # container auxiliar de inicialização
    {
      name      = local.init_container_name
      image     = var.init_container_image
      essential = false

      entryPoint = ["/bin/sh", "-c"]

      command = [
        <<-EOT
          set -eu

          echo "Iniciando download dos arquivos web"

          aws s3 sync "${local.web_s3_uri}" "${local.web_mount_path}" \
            --region "${var.aws_region}" \
            --delete \
            --no-progress

          test -s "${local.web_mount_path}/index.html"

          echo "Arquivos web preparados com sucesso"
        EOT
      ]

      startTimeout = 120

      environment = [
        {
          name  = "AWS_DEFAULT_REGION"
          value = var.aws_region
        },
        {
          name  = "AWS_PAGER"
          value = ""
        }
      ]

      mountPoints = [
        {
          sourceVolume  = local.web_volume_name
          containerPath = local.web_mount_path
          readOnly      = false
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = var.log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = local.init_container_name
        }
      }
    },

    # container principal da aplicação
    {
      name      = var.container_name
      image     = var.container_image
      essential = true

      dependsOn = [
        {
          containerName = local.init_container_name
          condition     = "SUCCESS"
        }
      ]

      portMappings = [
        {
          containerPort = var.container_port
          protocol      = "tcp"
        }
      ]

      environmentFiles = [
        {
          value = var.config_object_arn
          type  = "s3"
        }
      ]

      environment = [
        {
          name  = "WEB_CONTENT_HASH"
          value = var.web_content_hash
        }
      ]

      mountPoints = [
        {
          sourceVolume  = local.web_volume_name
          containerPath = local.nginx_mount_path
          readOnly      = true
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"

        options = {
          "awslogs-group"         = var.log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = var.container_name
        }
      }
    }
  ])

  lifecycle {
    precondition {
      condition     = var.container_name != local.init_container_name
      error_message = "O container principal não pode utilizar o nome 'web-init', reservado ao container de inicialização."
    }
  }

  tags = {
    Name = "${var.name_prefix}-task"
  }
}


#---------------------------------
# serviço ECS Fargate
#---------------------------------
resource "aws_ecs_service" "main" {
  name            = "${var.name_prefix}-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.main.arn

  launch_type      = "FARGATE"
  platform_version = "1.4.0"
  desired_count    = var.desired_count

  wait_for_steady_state = true

  health_check_grace_period_seconds = 60

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.public_subnet_ids
    security_groups  = [var.ecs_security_group_id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = var.container_name
    container_port   = var.container_port
  }

  propagate_tags = "SERVICE"

  tags = {
    Name = "${var.name_prefix}-service"
  }
}