variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "vpc_id" {
  description = "Identificador da VPC"
  type        = string
  nullable    = false
}

variable "public_subnet_ids" {
  description = "Identificadores das subnets publicas"
  type        = list(string)
  nullable    = false
}

variable "alb_security_group_id" {
  description = "Identificador do Security Group do ALB"
  type        = string
  nullable    = false
}

variable "alb_http_port" {
  description = "Porta HTTP do Application Load Balancer"
  type        = number
  nullable    = false
}

variable "alb_https_port" {
  description = "Porta HTTPS do Application Load Balancer"
  type        = number
  nullable    = false
}

variable "certificate_arn" {
  description = "ARN do certificado TLS emitido pelo ACM"
  type        = string
  nullable    = false
}

variable "container_port" {
  description = "Porta utilizada pelo container da aplicacao"
  type        = number
  nullable    = false
}

variable "health_check_path" {
  description = "Caminho HTTP utilizado na verificacao de saude"
  type        = string
  nullable    = false
}