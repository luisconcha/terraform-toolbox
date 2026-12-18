#------------------------------
# rede
#------------------------------

output "vpc_id" {
  description = "Identificador da VPC"
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Identificadores das subnets publicas"
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Identificadores das subnets privadas"
  value       = module.network.private_subnet_ids
}

output "isolated_subnet_ids" {
  description = "Identificadores das subnets isoladas"
  value       = module.network.isolated_subnet_ids
}

output "s3_prefix_list_id" {
  description = "Identificador da prefix list do endpoint S3"
  value       = module.network.s3_prefix_list_id
}

#---------------------------
# armazenamento
#---------------------------

output "bronze_bucket_name" {
  description = "Nome do bucket S3 da camada Bronze"
  value       = module.storage.bucket_name
}

output "bronze_bucket_arn" {
  description = "ARN do bucket S3 da camada Bronze"
  value       = module.storage.bucket_arn
}

#---------------------------
# logs
#---------------------------

output "log_group_name" {
  description = "Nome do CloudWatch Log Group"
  value       = module.logging.log_group_name
}

output "log_group_arn" {
  description = "ARN do CloudWatch Log Group"
  value       = module.logging.log_group_arn
}

#---------------------------
# segurança
#---------------------------

output "alb_security_group_id" {
  description = "ID do Security Group do ALB"
  value       = module.security.alb_security_group_id
}

output "web_security_group_id" {
  description = "ID do Security Group da task Web API"
  value       = module.security.web_security_group_id
}

output "etl_security_group_id" {
  description = "ID do Security Group da task ETL"
  value       = module.security.etl_security_group_id
}

output "migration_security_group_id" {
  description = "ID do Security Group da task Migration"
  value       = module.security.migration_security_group_id
}

output "rds_security_group_id" {
  description = "ID do Security Group do RDS"
  value       = module.security.rds_security_group_id
}

#--------------------------------------
# outputs do módulo de banco de dados
#--------------------------------------
output "db_instance_id" {
  description = "Identificador da instancia RDS"
  value       = module.database.db_instance_id
}

output "db_instance_arn" {
  description = "ARN da instancia RDS"
  value       = module.database.db_instance_arn
}

output "db_address" {
  description = "Endereco DNS da instancia RDS"
  value       = module.database.db_address
}

output "db_port" {
  description = "Porta de conexao do PostgreSQL"
  value       = module.database.db_port
}

output "db_name" {
  description = "Nome do banco de dados PostgreSQL"
  value       = module.database.db_name
}

output "db_master_username" {
  description = "Nome do usuario administrativo do PostgreSQL"
  value       = module.database.db_master_username
}

output "db_master_secret_arn" {
  description = "ARN do segredo administrativo gerenciado pelo RDS"
  value       = module.database.db_master_secret_arn
}

#--------------------------------------
# secrets manager
#--------------------------------------
output "etl_secret_arn" {
  description = "ARN do segredo da aplicacao ETL"
  value       = module.secrets.etl_secret_arn
}

output "api_secret_arn" {
  description = "ARN do segredo da aplicacao API"
  value       = module.secrets.api_secret_arn
}

#--------------------------------------
# IAM
#--------------------------------------
output "web_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao Web"
  value       = module.iam.web_execution_role_arn
}

output "etl_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao ETL"
  value       = module.iam.etl_execution_role_arn
}

output "migration_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao Migration"
  value       = module.iam.migration_execution_role_arn
}

output "etl_task_role_arn" {
  description = "ARN da Task Role da aplicacao ETL"
  value       = module.iam.etl_task_role_arn
}

output "scheduler_role_arn" {
  description = "ARN da Role do EventBridge Scheduler"
  value       = module.iam.scheduler_role_arn
}

#--------------------------------------
# Application Load Balancer
#--------------------------------------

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

output "http_listener_arn" {
  description = "ARN do Listener HTTP"
  value       = module.alb.http_listener_arn
}

output "https_listener_arn" {
  description = "ARN do Listener HTTPS"
  value       = module.alb.https_listener_arn
}

#----------------------------------
# Web Application Firewall (WAF)
#----------------------------------
output "web_acl_arn" {
  description = "ARN da Web ACL"
  value       = module.waf.web_acl_arn
}

output "web_acl_id" {
  description = "Identificador da Web ACL"
  value       = module.waf.web_acl_id
}

output "web_acl_name" {
  description = "Nome da Web ACL"
  value       = module.waf.web_acl_name
}


#----------------------------------
# ECS
#----------------------------------
output "ecs_cluster_id" {
  description = "Identificador do cluster ECS"
  value       = module.ecs.cluster_id
}

output "ecs_cluster_arn" {
  description = "ARN do cluster ECS"
  value       = module.ecs.cluster_arn
}

output "ecs_cluster_name" {
  description = "Nome do cluster ECS"
  value       = module.ecs.cluster_name
}

output "migration_task_definition_arn" {
  description = "ARN da Task Definition de Migration"
  value       = module.ecs.migration_task_definition_arn
}

output "etl_task_definition_arn" {
  description = "ARN da Task Definition do ETL"
  value       = module.ecs.etl_task_definition_arn
}

output "web_task_definition_arn" {
  description = "ARN da Task Definition da aplicacao Web"
  value       = module.ecs.web_task_definition_arn
}

output "web_service_id" {
  description = "Identificador do ECS Service Web"
  value       = module.ecs.web_service_id
}

output "web_service_name" {
  description = "Nome do ECS Service Web"
  value       = module.ecs.web_service_name
}

#----------------------------------
#  EventBridge Scheduler
#----------------------------------
output "schedule_group_name" {
  description = "Scheduler group name"
  value       = module.scheduler.schedule_group_name
}

output "schedule_group_arn" {
  description = "Scheduler group ARN"
  value       = module.scheduler.schedule_group_arn
}

output "schedule_name" {
  description = "ETL schedule name"
  value       = module.scheduler.schedule_name
}

output "schedule_arn" {
  description = "ETL schedule ARN"
  value       = module.scheduler.schedule_arn
}

output "schedule_state" {
  description = "ETL schedule state"
  value       = module.scheduler.schedule_state
}

#----------------------------------
#  ACM
#----------------------------------

output "certificate_arn" {
  description = "ARN do certificado ACM"
  value       = module.acm.certificate_arn
}

output "domain_validation_options" {
  description = "Registros DNS necessarios para validar o certificado"
  value       = module.acm.domain_validation_options
}