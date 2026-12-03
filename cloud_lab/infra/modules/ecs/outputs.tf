output "cluster_name" {
  description = "Nome do cluster ECS"
  value       = aws_ecs_cluster.main.name
}

output "cluster_arn" {
  description = "ARN do cluster ECS"
  value       = aws_ecs_cluster.main.arn
}

output "task_definition_arn" {
  description = "ARN da Task Definition"
  value       = aws_ecs_task_definition.main.arn
}

output "service_name" {
  description = "Nome do ECS Service"
  value       = aws_ecs_service.main.name
}

output "service_arn" {
  description = "ARN do ECS Service"
  value       = aws_ecs_service.main.id
}