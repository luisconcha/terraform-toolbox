#--------------------------------------
# identificacao e contexto AWS
#--------------------------------------
variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "account_id" {
  description = "Identificador da conta AWS"
  type        = string
  nullable    = false
}

variable "aws_region" {
  description = "Regiao AWS utilizada pelo projeto"
  type        = string
  nullable    = false
}

variable "aws_partition" {
  description = "Particao AWS utilizada na composicao dos ARNs"
  type        = string
  nullable    = false
}

#--------------------------------------
# secrets Manager
#--------------------------------------
variable "api_secret_arn" {
  description = "ARN do segredo da aplicacao API"
  type        = string
  nullable    = false
}

variable "etl_secret_arn" {
  description = "ARN do segredo da aplicacao ETL"
  type        = string
  nullable    = false
}

variable "db_master_secret_arn" {
  description = "ARN do segredo administrativo do RDS"
  type        = string
  nullable    = false
}

#--------------------------------------
# armazenamento bronze
#--------------------------------------
variable "bronze_bucket_arn" {
  description = "ARN do bucket S3 da camada Bronze"
  type        = string
  nullable    = false
}

#--------------------------------------
# ECS e scheduler
#--------------------------------------
variable "ecs_cluster_name" {
  description = "Nome do cluster ECS"
  type        = string
  nullable    = false
}

variable "etl_task_family" {
  description = "Familia da Task Definition da aplicacao ETL"
  type        = string
  nullable    = false
}

variable "scheduler_group_name" {
  description = "Nome do grupo de agendamentos do EventBridge Scheduler"
  type        = string
  nullable    = false
}