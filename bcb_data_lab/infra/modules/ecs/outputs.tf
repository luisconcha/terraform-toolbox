output "cluster_id" {
  description = "Identificador do cluster ECS"
  value       = aws_ecs_cluster.main.id
}

output "cluster_arn" {
  description = "ARN do cluster ECS"
  value       = aws_ecs_cluster.main.arn
}

output "cluster_name" {
  description = "Nome do cluster ECS"
  value       = aws_ecs_cluster.main.name
}

output "migration_task_definition_arn" {
  description = "ARN da Task Definition de Migration"
  value       = aws_ecs_task_definition.migration.arn
}

output "etl_task_definition_arn" {
  description = "ARN da Task Definition do ETL"
  value       = aws_ecs_task_definition.etl.arn
}

output "web_task_definition_arn" {
  description = "ARN da Task Definition da aplicacao Web"
  value       = aws_ecs_task_definition.web.arn
}

output "web_service_id" {
  description = "Identificador do ECS Service Web"
  value       = aws_ecs_service.web.id
}

output "web_service_name" {
  description = "Nome do ECS Service Web"
  value       = aws_ecs_service.web.name
}