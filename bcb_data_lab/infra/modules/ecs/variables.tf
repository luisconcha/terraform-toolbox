#--------------------------------------
# ECS Cluster
#--------------------------------------
variable "ecs_cluster_name" {
  description = "Nome do cluster ECS"
  type        = string
  nullable    = false
}

#--------------------------------------
# Configuracoes gerais
#--------------------------------------
variable "name_prefix" {
  description = "Prefixo dos recursos ECS"
  type        = string
  nullable    = false
}

variable "aws_region" {
  description = "Regiao AWS"
  type        = string
  nullable    = false
}

#--------------------------------------
# Imagem Migration
#--------------------------------------
variable "migration_image" {
  description = "URI da imagem Migration no ECR"
  type        = string
  nullable    = false
}

#--------------------------------------
# IAM
#--------------------------------------
variable "migration_execution_role_arn" {
  description = "ARN da Execution Role da Migration Task"
  type        = string
  nullable    = false
}

#--------------------------------------
# PostgreSQL
#--------------------------------------
variable "db_address" {
  description = "Endereco DNS da instancia RDS"
  type        = string
  nullable    = false
}

variable "db_port" {
  description = "Porta do PostgreSQL"
  type        = number
  nullable    = false
}

variable "db_name" {
  description = "Nome do banco de dados PostgreSQL"
  type        = string
  nullable    = false
}

#--------------------------------------
# Secrets Manager
#--------------------------------------
variable "db_master_secret_arn" {
  description = "ARN do segredo administrativo do RDS"
  type        = string
  nullable    = false
}

variable "etl_secret_arn" {
  description = "ARN do segredo do ETL"
  type        = string
  nullable    = false
}

variable "api_secret_arn" {
  description = "ARN do segredo da API"
  type        = string
  nullable    = false
}

#--------------------------------------
# CloudWatch Logs
#--------------------------------------
variable "log_group_name" {
  description = "Nome do Log Group do ECS"
  type        = string
  nullable    = false
}

#--------------------------------------
# Imagem Backend
#--------------------------------------
variable "backend_image" {
  description = "URI da imagem Backend no ECR"
  type        = string
  nullable    = false
}

#--------------------------------------
# ETL
#--------------------------------------
variable "etl_task_family" {
  description = "Familia da Task Definition do ETL"
  type        = string
  nullable    = false
}

variable "etl_execution_role_arn" {
  description = "ARN da Execution Role do ETL"
  type        = string
  nullable    = false
}

variable "etl_task_role_arn" {
  description = "ARN da Task Role do ETL"
  type        = string
  nullable    = false
}

#--------------------------------------
# Bronze
#--------------------------------------
variable "bronze_bucket_name" {
  description = "Nome do bucket S3 da camada Bronze"
  type        = string
  nullable    = false
}

#--------------------------------------
# Backend
#--------------------------------------
variable "app_env" {
  description = "Ambiente da aplicacao"
  type        = string
  nullable    = false
}

variable "backend_environment" {
  description = "Configuracoes compartilhadas do Backend"
  type        = map(string)
  nullable    = false
}

#--------------------------------------
# Web/API
#--------------------------------------
variable "web_image" {
  description = "URI da imagem Web no ECR"
  type        = string
  nullable    = false
}

variable "web_execution_role_arn" {
  description = "ARN da Execution Role da aplicacao Web"
  type        = string
  nullable    = false
}


#--------------------------------------
# ECS Service
#--------------------------------------
variable "private_subnet_ids" {
  description = "IDs das sub-redes privadas"
  type        = list(string)
  nullable    = false
}

variable "web_security_group_id" {
  description = "ID do Security Group da aplicacao Web"
  type        = string
  nullable    = false
}

variable "target_group_arn" {
  description = "ARN do Target Group do ALB"
  type        = string
  nullable    = false
}

variable "web_desired_count" {
  description = "Quantidade desejada de tasks Web"
  type        = number
  default     = 0
  nullable    = false
}