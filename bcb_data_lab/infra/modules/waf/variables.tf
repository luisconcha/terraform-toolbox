variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "alb_arn" {
  description = "ARN do Application Load Balancer protegido pelo WAF"
  type        = string
  nullable    = false
}

variable "rate_limit" {
  description = "Limite de requisicoes por IP em uma janela de 300 segundos"
  type        = number
  nullable    = false
}