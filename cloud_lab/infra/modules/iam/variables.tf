variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos IAM"
  type        = string
  nullable    = false
}

variable "bucket_arn" {
  description = "ARN do bucket S3 que armazena os artefatos da aplicacao"
  type        = string
  nullable    = false
}

variable "object_arn" {
  description = "ARN do objeto de configuracao armazenado no S3"
  type        = string
  nullable    = false
}

variable "web_object_prefix" {
  description = "Prefixo dos objetos da aplicacao web no bucket S3"
  type        = string
  nullable    = false

  validation {
    condition = (
      length(trimspace(var.web_object_prefix)) > 0 &&
      !startswith(var.web_object_prefix, "/") &&
      endswith(var.web_object_prefix, "/")
    )
    error_message = "O prefixo deve ser preenchido, não pode começar com '/' e precisa terminar com '/' (ex: 'web/')."
  }
}