resource "aws_cloudwatch_log_group" "main" {
  name              = "/ecs/${var.name_prefix}"
  retention_in_days = var.retention_in_days
  log_group_class   = "STANDARD"

  tags = {
    Name = "/ecs/${var.name_prefix}"
  }
}
