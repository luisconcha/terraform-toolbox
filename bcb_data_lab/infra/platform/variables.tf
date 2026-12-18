#--------------------------------------
# identificação do projeto
#--------------------------------------

variable "prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  default     = "lacc"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,9}$", var.prefix))
    error_message = "O prefixo deve conter de 2 a 10 caracteres alfanumericos minusculos e iniciar com uma letra"
  }
}

variable "project_name" {
  description = "Nome utilizado para identificar o projeto"
  type        = string
  default     = "bcb-data-lab"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,13}[a-z0-9]$", var.project_name))
    error_message = "O nome do projeto deve conter de 2 a 15 caracteres, iniciar com letra e terminar com um caractere alfanumerico"
  }
}

variable "environment" {
  description = "Ambiente de implantacao da infraestrutura"
  type        = string
  default     = "dev"
  nullable    = false

  validation {
    condition     = contains(["dev", "hml", "prd"], var.environment)
    error_message = "O ambiente deve ser dev, hml ou prd"
  }
}

#--------------------------------------
# configuração AWS
#--------------------------------------

variable "aws_region" {
  description = "Região AWS utilizada no provisionamento"
  type        = string
  default     = "us-east-2"
  nullable    = false

  validation {
    condition     = length(trimspace(var.aws_region)) > 0
    error_message = "A região AWS nao pode ser vazia"
  }
}

#--------------------------------------
# configuração de rede
#--------------------------------------

variable "vpc_cidr" {
  description = "Bloco CIDR IPv4 da VPC"
  type        = string
  default     = "10.0.0.0/16"
  nullable    = false
}

variable "public_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets publicas"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
  nullable    = false
}

variable "private_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets privadas"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
  nullable    = false
}

variable "isolated_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets isoladas"
  type        = list(string)
  default     = ["10.0.21.0/24", "10.0.22.0/24"]
  nullable    = false
}

variable "availability_zones" {
  description = "Zonas de disponibilidade utilizadas pelas subnets"
  type        = list(string)
  default     = ["us-east-2a", "us-east-2b"]
  nullable    = false
}

#--------------------------------------
# configuração de armazenamento
#--------------------------------------

variable "raw_retention_days" {
  description = "Periodo de retencao dos dados RAW em dias"
  type        = number
  default     = 30
  nullable    = false
}

variable "noncurrent_version_retention_days" {
  description = "Periodo de retencao das versoes anteriores em dias"
  type        = number
  default     = 7
  nullable    = false
}

#--------------------------------------
# configuração de logs
#--------------------------------------

variable "log_retention_in_days" {
  description = "Periodo de retencao dos logs do CloudWatch em dias"
  type        = number
  default     = 7
  nullable    = false
}

#--------------------------------------
# configuração de segurança
#--------------------------------------
variable "allowed_ipv4_cidr" {
  description = "CIDR IPv4 autorizado a acessar o ALB"
  type        = string
  nullable    = false
}

#--------------------------------------
# configuração do RDS PostgreSQL
#--------------------------------------
variable "db_engine_version" {
  description = "Versao do engine PostgreSQL"
  type        = string
  default     = "17.12"
  nullable    = false
}

variable "db_instance_class" {
  description = "Classe da instancia RDS"
  type        = string
  default     = "db.t4g.micro"
  nullable    = false
}

variable "db_allocated_storage" {
  description = "Capacidade de armazenamento do RDS em GiB"
  type        = number
  default     = 20
  nullable    = false
}

variable "db_name" {
  description = "Nome inicial do banco de dados PostgreSQL"
  type        = string
  default     = "bcb_data"
  nullable    = false
}

variable "db_master_username" {
  description = "Nome do usuario administrativo do PostgreSQL"
  type        = string
  default     = "db_admin"
  nullable    = false
}

variable "db_backup_retention_period" {
  description = "Periodo de retencao dos backups automaticos em dias"
  type        = number
  default     = 1
  nullable    = false
}

#--------------------------------------
# secrets manager
#--------------------------------------

# Durante o desenvolvimento, utilizar sufixos como "-01", "-02"
# para evitar conflitos com nomes de segredos em processo de exclusão
# No deploy definitivo, utilizar uma string vazia.
variable "secret_name_suffix" {
  description = "Sufixo opcional para a nomenclatura dos segredos"
  type        = string
  default     = ""
  nullable    = false
}

#------------------------------------------
# configuração do Application Load Balancer
#-----------------------------------------

variable "alb_http_port" {
  description = "Porta HTTP do Application Load Balancer"
  type        = number
  default     = 80
  nullable    = false
}

variable "alb_https_port" {
  description = "Porta HTTPS do Application Load Balancer"
  type        = number
  default     = 443
  nullable    = false
}

variable "container_port" {
  description = "Porta utilizada pelo container da aplicacao"
  type        = number
  default     = 80
  nullable    = false
}

variable "health_check_path" {
  description = "Caminho HTTP utilizado na verificacao de saude"
  type        = string
  default     = "/api/ready"
  nullable    = false
}

#--------------------------------------
# Configuração do ECS
#--------------------------------------
variable "backend_image_tag" {
  description = "Tag da imagem Backend no ECR"
  type        = string
  nullable    = false
}

variable "web_image_tag" {
  description = "Tag da imagem Web no ECR"
  type        = string
  nullable    = false
}

variable "migration_image_tag" {
  description = "Tag da imagem Migration no ECR"
  type        = string
  nullable    = false
}

variable "web_desired_count" {
  description = "Quantidade desejada de tasks Web"
  type        = number
  default     = 0
  nullable    = false
}

#--------------------------------------
# Configuração do Scheduler
#--------------------------------------
variable "schedule_expression" {
  description = "ETL schedule expression"
  type        = string
  default     = "cron(0 6 * * ? *)"
  nullable    = false
}

variable "schedule_timezone" {
  description = "ETL schedule timezone"
  type        = string
  default     = "America/Sao_Paulo"
  nullable    = false
}

variable "schedule_enabled" {
  description = "Enable ETL schedule"
  type        = bool
  default     = false
  nullable    = false
}

#------------------------------------------------
# Certificado TLS
#------------------------------------------------
variable "domain_name" {
  description = "Nome do dominio utilizado no certificado TLS"
  type        = string
  nullable    = false
}

#------------------------------------------------
# Web ACL do Web Application Firewall (WAF)
#------------------------------------------------
variable "waf_rate_limit" {
  description = "Limite de requisicoes por IP em uma janela de 300 segundos"
  type        = number
  default     = 500
  nullable    = false
}