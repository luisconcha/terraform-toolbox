#--------------------------------------
# DB Subnet Group
#--------------------------------------
resource "aws_db_subnet_group" "main" {
  name        = "${var.name_prefix}-db-subnet-group"
  description = "Subnet Group do RDS PostgreSQL"
  subnet_ids  = var.isolated_subnet_ids

  tags = {
    Name = "${var.name_prefix}-db-subnet-group"
  }
}

#--------------------------------------
# DB Parameter Group
#--------------------------------------
resource "aws_db_parameter_group" "main" {
  name        = "${var.name_prefix}-db-parameter-group"
  family      = "postgres17"
  description = "Parameter Group do RDS PostgreSQL"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }

  tags = {
    Name = "${var.name_prefix}-db-parameter-group"
  }
}

#--------------------------------------
# Instância RDS PostgreSQL
#--------------------------------------
resource "aws_db_instance" "main" {
  identifier = "${var.name_prefix}-rds"

  # Engine e dimensionamento
  engine         = "postgres"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  # Armazenamento
  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = 0
  storage_type          = "gp3"
  storage_encrypted     = true

  # Banco de dados e credenciais
  db_name                     = var.db_name
  username                    = var.db_master_username
  manage_master_user_password = true

  # Rede e segurança
  port                   = 5432
  db_subnet_group_name   = aws_db_subnet_group.main.name
  parameter_group_name   = aws_db_parameter_group.main.name
  vpc_security_group_ids = [var.rds_security_group_id]
  publicly_accessible    = false
  multi_az               = false

  # Backup e desprovisionamento
  backup_retention_period  = var.db_backup_retention_period
  skip_final_snapshot      = true
  delete_automated_backups = true
  deletion_protection      = false

  # Manutenção e monitoramento
  auto_minor_version_upgrade = false
  apply_immediately          = true
  monitoring_interval        = 0

  tags = {
    Name = "${var.name_prefix}-rds"
  }
}