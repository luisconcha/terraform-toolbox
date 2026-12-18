variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "retention_in_days" {
  description = "Periodo de retencao dos logs em dias"
  type        = number
  nullable    = false

  validation {
    condition = contains([
      1, 3, 5, 7, 14, 30, 60, 90,
      120, 150, 180, 365, 400, 545,
      731, 1096, 1827, 2192, 2557,
      2922, 3288, 3653
    ], var.retention_in_days)

    error_message = "O período de retenção deve corresponder a um valor suportado pelo CloudWatch Logs"
  }
}
