output "execution_role_name" {
  description = "Nome da Execution Role do ECS"
  value       = aws_iam_role.ecs_execution.name
}

output "execution_role_arn" {
  description = "ARN da Execution Role do ECS"
  value       = aws_iam_role.ecs_execution.arn

  depends_on = [
    aws_iam_role_policy_attachment.ecs_execution,
    aws_iam_role_policy_attachment.s3_config
  ]
}

output "task_role_arn" {
  description = "ARN da Task Role do ECS"
  value       = aws_iam_role.ecs_task.arn

  depends_on = [
    aws_iam_role_policy_attachment.s3_web
  ]
}