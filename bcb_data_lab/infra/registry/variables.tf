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