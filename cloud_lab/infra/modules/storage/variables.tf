variable "bucket_name" {
  description = "Nome do bucket S3 utilizado pelo projeto"
  type        = string
  nullable    = false
}

variable "config_object_key" {
  description = "Chave do objeto de configuracao armazenado no bucket S3"
  type        = string
  nullable    = false
}

variable "config_source_file" {
  description = "Caminho local do arquivo de configuracao da aplicacao"
  type        = string
  nullable    = false
}

variable "web_source_dir" {
  description = "Diretorio local dos arquivos da aplicacao web"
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