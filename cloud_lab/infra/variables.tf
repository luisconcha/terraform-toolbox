#---------------------------------------------
# identificação do projeto
#---------------------------------------------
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
  default     = "cloud-lab"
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

#---------------------------------------------
#   configuração AWS
#---------------------------------------------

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

#---------------------------------------------
#   configuração de rede
#---------------------------------------------

variable "vpc_cidr" {
  description = "Bloco CIDR IPv4 da VPC"
  type        = string
  default     = "10.0.0.0/16"
  nullable    = false
}

variable "public_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets publicas"
  type        = list(string)
  nullable    = false

  default = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]
}

#---------------------------------------------
#   configuração de segurança e comunicação
#---------------------------------------------

variable "alb_port" {
  description = "Porta TCP de entrada do Application Load Balancer"
  type        = number
  default     = 80
  nullable    = false
}

variable "container_port" {
  description = "Porta TCP utilizada pelo container da aplicacao"
  type        = number
  default     = 80
  nullable    = false
}

variable "allowed_ingress_cidr" {
  description = "Bloco CIDR IPv4 autorizado a acessar o ALB"
  type        = string
  default     = "0.0.0.0/0"
  nullable    = false
}

#---------------------------------------------
#   configuração de logging
#---------------------------------------------
variable "log_retention_in_days" {
  description = "Periodo de retencao dos logs em dias"
  type        = number
  default     = 7
  nullable    = false
}

#---------------------------------------------
#  configuração de Application Load Balancer
#---------------------------------------------
variable "health_check_path" {
  description = "Caminho HTTP utilizado no health check da aplicacao"
  type        = string
  default     = "/"
  nullable    = false
}

#---------------------------------------------
#  configuração do ECS Fargate
#---------------------------------------------
variable "init_container_image" {
  description = "Imagem Docker utilizada pelo container auxiliar AWS CLI"
  type        = string
  default     = "public.ecr.aws/aws-cli/aws-cli:2.27.41"
  nullable    = false
}

variable "container_name" {
  description = "Nome do container da aplicacao"
  type        = string
  default     = "nginx"
  nullable    = false
}

variable "container_image" {
  description = "Imagem Docker utilizada pela aplicacao"
  type        = string
  default     = "nginx:1.28-alpine"
  nullable    = false
}

variable "task_cpu" {
  description = "Quantidade de CPU alocada para a tarefa Fargate"
  type        = number
  default     = 256
  nullable    = false
}

variable "task_memory" {
  description = "Quantidade de memória em MiB da tarefa Fargate"
  type        = number
  default     = 512
  nullable    = false
}

variable "desired_count" {
  description = "Quantidade desejada de tarefas ECS"
  type        = number
  default     = 1
  nullable    = false
}