variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "isolated_subnet_ids" {
  description = "IDs das sub-redes isoladas destinadas ao RDS"
  type        = list(string)
  nullable    = false
}

variable "rds_security_group_id" {
  description = "ID do Security Group do RDS"
  type        = string
  nullable    = false
}

variable "db_engine_version" {
  description = "Versao do engine PostgreSQL"
  type        = string
  nullable    = false
}

variable "db_instance_class" {
  description = "Classe da instancia RDS"
  type        = string
  nullable    = false
}

variable "db_allocated_storage" {
  description = "Capacidade de armazenamento do RDS em GiB"
  type        = number
  nullable    = false

  validation {
    condition = (
      var.db_allocated_storage >= 20 &&
      floor(var.db_allocated_storage) == var.db_allocated_storage
    )
    error_message = "O armazenamento deve ser um número inteiro de pelo menos 20 GiB."
  }
}

variable "db_name" {
  description = "Nome inicial do banco de dados PostgreSQL"
  type        = string
  nullable    = false
}

variable "db_master_username" {
  description = "Nome do usuario administrativo do PostgreSQL"
  type        = string
  nullable    = false
}

variable "db_backup_retention_period" {
  description = "Periodo de retencao dos backups automaticos em dias"
  type        = number
  nullable    = false

  validation {
    condition = (
      var.db_backup_retention_period >= 0 &&
      var.db_backup_retention_period <= 35 &&
      floor(var.db_backup_retention_period) == var.db_backup_retention_period
    )
    error_message = "O período de retenção deve ser um número inteiro entre 0 e 35 dias."
  }
}