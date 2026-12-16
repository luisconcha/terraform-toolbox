output "db_instance_id" {
  description = "Identificador da instancia RDS"
  value       = aws_db_instance.main.identifier
}

output "db_instance_arn" {
  description = "ARN da instancia RDS"
  value       = aws_db_instance.main.arn
}

output "db_address" {
  description = "Endereco DNS da instancia RDS"
  value       = aws_db_instance.main.address
}

output "db_port" {
  description = "Porta de conexao do PostgreSQL"
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "Nome do banco de dados PostgreSQL"
  value       = aws_db_instance.main.db_name
}

output "db_master_username" {
  description = "Nome do usuario administrativo do PostgreSQL"
  value       = aws_db_instance.main.username
}

output "db_master_secret_arn" {
  description = "ARN do segredo administrativo gerenciado pelo RDS"
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}