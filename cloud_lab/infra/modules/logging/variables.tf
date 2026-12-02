variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "retention_in_days" {
  description = "Periodo de retencao dos logs em dias"
  type        = number
  nullable    = false
}