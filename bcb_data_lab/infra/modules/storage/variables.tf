variable "bucket_name" {
  description = "Nome globalmente unico do bucket S3"
  type        = string
  nullable    = false
}

variable "raw_retention_days" {
  description = "Periodo de retencao dos dados RAW em dias"
  type        = number
  nullable    = false

  validation {
    condition = (
      var.raw_retention_days >= 1 &&
      floor(var.raw_retention_days) == var.raw_retention_days
    )
    error_message = "A retenção dos dados RAW deve ser um número inteiro positivo"
  }
}

variable "noncurrent_version_retention_days" {
  description = "Periodo de retencao das versoes anteriores em dias"
  type        = number
  nullable    = false

  validation {
    condition = (
      var.noncurrent_version_retention_days >= 1 &&
      floor(var.noncurrent_version_retention_days) == var.noncurrent_version_retention_days
    )
    error_message = "A retenção das versões anteriores deve ser um número inteiro positivo"
  }
}