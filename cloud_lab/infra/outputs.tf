#----------------------------------
# Infraestrutura de rede
#----------------------------------
output "vpc_id" {
  description = "Identificador da VPC do projeto"
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Identificadores das subnets publicas do projeto"
  value       = module.network.public_subnet_ids
}

#----------------------------------
# Segurança e controle de acesso
#----------------------------------
output "alb_security_group_id" {
  description = "Identificador do Security Group do ALB"
  value       = module.security.alb_security_group_id
}

output "ecs_security_group_id" {
  description = "Identificador do Security Group do ECS"
  value       = module.security.ecs_security_group_id
}

#----------------------------------------------------
# Armazenamento da configuração e dos artefatos web
#----------------------------------------------------
output "bucket_name" {
  description = "Nome do bucket S3 da aplicacao"
  value       = module.storage.bucket_name
}

output "bucket_arn" {
  description = "ARN do bucket S3 da aplicacao"
  value       = module.storage.bucket_arn
}

output "config_object_arn" {
  description = "ARN do objeto de configuracao da aplicacao"
  value       = module.storage.object_arn
}

output "web_object_prefix" {
  description = "Prefixo dos objetos da aplicacao web no S3"
  value       = module.storage.web_object_prefix
}

output "web_content_hash" {
  description = "Hash SHA-256 dos arquivos da aplicacao web"
  value       = module.storage.web_content_hash
}

#-------------------------------------
# Identidade e permissões de acesso
#-------------------------------------
output "execution_role_name" {
  description = "Nome da Execution Role do ECS"
  value       = module.iam.execution_role_name
}

output "execution_role_arn" {
  description = "ARN da Execution Role do ECS"
  value       = module.iam.execution_role_arn
}

output "task_role_arn" {
  description = "ARN da Task Role do ECS"
  value       = module.iam.task_role_arn
}

#----------------------------------
# Logging e observabilidade
#----------------------------------
output "log_group_name" {
  description = "Nome do Log Group da aplicacao"
  value       = module.logging.log_group_name
}

output "log_group_arn" {
  description = "ARN do Log Group da aplicacao"
  value       = module.logging.log_group_arn
}

#----------------------------------
# Application Load Balancer
#----------------------------------
output "alb_arn" {
  description = "ARN do Application Load Balancer"
  value       = module.alb.alb_arn
}

output "alb_dns_name" {
  description = "Nome DNS publico do Application Load Balancer"
  value       = module.alb.alb_dns_name
}

output "target_group_arn" {
  description = "ARN do Target Group da aplicacao"
  value       = module.alb.target_group_arn
}

output "listener_arn" {
  description = "ARN do Listener HTTP"
  value       = module.alb.listener_arn
}

#----------------------------------
# ECS Fargate
#----------------------------------
output "cluster_name" {
  description = "Nome do cluster ECS"
  value       = module.ecs.cluster_name
}

output "cluster_arn" {
  description = "ARN do cluster ECS"
  value       = module.ecs.cluster_arn
}

output "task_definition_arn" {
  description = "ARN da Task Definition"
  value       = module.ecs.task_definition_arn
}

output "service_name" {
  description = "Nome do ECS Service"
  value       = module.ecs.service_name
}

output "service_arn" {
  description = "ARN do ECS Service"
  value       = module.ecs.service_arn
}

#----------------------------------
# Endpoint público da aplicação
#----------------------------------
output "application_url" {
  description = "URL publica de acesso a aplicacao"
  value       = "http://${module.alb.alb_dns_name}:${var.alb_port}"
}