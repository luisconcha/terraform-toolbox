output "log_group_name" {
  description = "Nome do Log Group utilizado pelo ECS"
  value       = aws_cloudwatch_log_group.main.name
}

output "log_group_arn" {
  description = "ARN do Log Group utilizado pelo ECS"
  value       = aws_cloudwatch_log_group.main.arn
}