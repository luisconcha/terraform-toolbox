variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "vpc_id" {
  description = "ID da VPC onde os Security Groups serao criados"
  type        = string
  nullable    = false
}

variable "allowed_ipv4_cidr" {
  description = "CIDR IPv4 autorizado a acessar o ALB"
  type        = string
  nullable    = false

  validation {
    condition = (
      can(cidrnetmask(var.allowed_ipv4_cidr)) &&
      (
        endswith(var.allowed_ipv4_cidr, "/32") ||
        var.allowed_ipv4_cidr == "0.0.0.0/0"
      )
    )
    error_message = "Informe um CIDR IPv4 válido com máscara /32 ou 0.0.0.0/0 para acesso público."
  }
}