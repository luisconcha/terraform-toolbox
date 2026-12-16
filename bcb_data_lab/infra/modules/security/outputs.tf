output "alb_security_group_id" {
  description = "ID do Security Group do ALB"
  value       = aws_security_group.alb.id
}

output "web_security_group_id" {
  description = "ID do Security Group da task Web API"
  value       = aws_security_group.web.id
}

output "etl_security_group_id" {
  description = "ID do Security Group da task ETL"
  value       = aws_security_group.etl.id
}

output "migration_security_group_id" {
  description = "ID do Security Group da task Migration"
  value       = aws_security_group.migration.id
}

output "rds_security_group_id" {
  description = "ID do Security Group do RDS"
  value       = aws_security_group.rds.id
}