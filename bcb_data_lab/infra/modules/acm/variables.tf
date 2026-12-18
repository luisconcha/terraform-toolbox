variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "domain_name" {
  description = "Nome do dominio utilizado no certificado TLS"
  type        = string
  nullable    = false
}