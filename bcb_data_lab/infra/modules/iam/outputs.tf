#--------------------------------------
# Execution Roles
#--------------------------------------
output "web_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao Web"
  value       = aws_iam_role.web_execution.arn
}

output "etl_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao ETL"
  value       = aws_iam_role.etl_execution.arn
}

output "migration_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao Migration"
  value       = aws_iam_role.migration_execution.arn
}

#--------------------------------------
# Task Role
#--------------------------------------
output "etl_task_role_arn" {
  description = "ARN da Task Role da aplicacao ETL"
  value       = aws_iam_role.etl_task.arn
}

#--------------------------------------
# Scheduler Role
#--------------------------------------
output "scheduler_role_arn" {
  description = "ARN da Role do EventBridge Scheduler"
  value       = aws_iam_role.scheduler.arn
}