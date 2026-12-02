variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos de seguranca"
  type        = string
  nullable    = false
}

variable "vpc_id" {
  description = "Identificador VPC onde os Segurity Groups serao criados"
  type        = string
  nullable    = false
}

variable "alb_port" {
  description = "Porta TCP de entrada no Application Load Balancer"
  type        = number
  nullable    = false

  validation {
    condition = (
        var.alb_port >= 1 &&
        var.alb_port <= 65535 &&
        floor(var.alb_port) == var.alb_port
    )
    error_message = "A porta do ALB deve ser um numero inteiro entre 1 e 65535"
  }
}

variable "container_port" {
  description = "Porta TCP utilizada pelo container da aplicacao"
  type        = number
  nullable    = false

  validation {
    condition = (
      var.container_port >= 1 &&
      var.container_port <= 65535 &&
      floor(var.container_port) == var.container_port
    )
    error_message = "A porta do container deve ser um numero inteiro entre 1 e 65535"
  }
}

variable "allowed_ingress_cidr" {
  description = "Bloco CIDR IPv4 autorizado a acessar o ALB"
  type        = string
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.allowed_ingress_cidr))
    error_message = "Informe um bloco CIDR IPv4 valido"
  }
}