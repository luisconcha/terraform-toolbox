resource "aws_scheduler_schedule_group" "main" {
  name = var.scheduler_group_name

  tags = {
    Name = var.scheduler_group_name
  }
}

resource "aws_scheduler_schedule" "etl" {
  name       = "${var.name_prefix}-etl-schedule"
  group_name = aws_scheduler_schedule_group.main.name

  description = "Executa o ETL incremental dos indicadores economicos"

  schedule_expression          = var.schedule_expression
  schedule_expression_timezone = var.schedule_timezone

  state = var.schedule_enabled ? "ENABLED" : "DISABLED"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = var.ecs_cluster_arn
    role_arn = var.scheduler_role_arn

    ecs_parameters {
      task_definition_arn = var.etl_task_definition_arn
      launch_type         = "FARGATE"
      platform_version    = "1.4.0"
      task_count          = 1

      network_configuration {
        subnets          = var.private_subnet_ids
        security_groups  = [var.etl_security_group_id]
        assign_public_ip = false
      }
    }

    retry_policy {
      maximum_event_age_in_seconds = 3600
      maximum_retry_attempts       = 2
    }
  }
}