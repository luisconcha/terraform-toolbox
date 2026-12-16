output "etl_secret_arn" {
  description = "ARN do segredo da aplicacao ETL"
  value       = aws_secretsmanager_secret.etl.arn
}

output "api_secret_arn" {
  description = "ARN do segredo da aplicacao API"
  value       = aws_secretsmanager_secret.api.arn
}