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