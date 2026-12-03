#-------------------------------------
# identificação e configuração geral
#-------------------------------------
variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

variable "aws_region" {
  description = "Regiao AWS utilizada pela aplicacao"
  type        = string
  nullable    = false
}

#-------------------------------------
# infraestrutura de rede
#-------------------------------------
variable "public_subnet_ids" {
  description = "Identificadores das subnets publicas"
  type        = list(string)
  nullable    = false
}

variable "ecs_security_group_id" {
  description = "Identificador do Security Group do ECS"
  type        = string
  nullable    = false
}

#-------------------------------------
# identidades e permissões
#-------------------------------------
variable "execution_role_arn" {
  description = "ARN da Execution Role do ECS"
  type        = string
  nullable    = false
}

variable "task_role_arn" {
  description = "ARN da Task Role do ECS"
  type        = string
  nullable    = false
}

#-----------------------------------------
# configuração e artefatos da aplicação
#-----------------------------------------
variable "config_object_arn" {
  description = "ARN do arquivo de configuracao armazenado no S3"
  type        = string
  nullable    = false
}

variable "bucket_name" {
  description = "Nome do bucket S3 que armazena os artefatos da aplicacao"
  type        = string
  nullable    = false
}

variable "web_object_prefix" {
  description = "Prefixo dos objetos da aplicacao web no bucket S3"
  type        = string
  nullable    = false
}

variable "web_content_hash" {
  description = "Hash SHA-256 dos caminhos e conteudos dos arquivos web"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-f0-9]{64}$", var.web_content_hash))
    error_message = "Informe um hash SHA-256 com 64 caracteres hexadecimais minúsculos, gerado a partir dos arquivos da aplicação web"
  }
}

#-------------------------------------
# observabilidade
#-------------------------------------
variable "log_group_name" {
  description = "Nome do Log Group utilizado pela aplicacao"
  type        = string
  nullable    = false
}

#------------------------------------
# distribuição de tráfego
#------------------------------------
variable "target_group_arn" {
  description = "ARN do Target Group associado ao ECS Service"
  type        = string
  nullable    = false
}

#------------------------------------
# containers
#------------------------------------
variable "init_container_image" {
  description = "Imagem do container auxiliar responsavel pelo download dos arquivos web"
  type        = string
  nullable    = false
}

variable "container_name" {
  description = "Nome do container da aplicacao"
  type        = string
  nullable    = false
}

variable "container_image" {
  description = "Imagem Docker utilizada pela aplicacao"
  type        = string
  nullable    = false
}

variable "container_port" {
  description = "Porta utilizada pelo container"
  type        = number
  nullable    = false
}

#------------------------------------
# capacidade computacional
#------------------------------------
variable "task_cpu" {
  description = "Quantidade de CPU alocada para a tarefa"
  type        = number
  nullable    = false
}

variable "task_memory" {
  description = "Quantidade de memoria em MiB alocada para a tarefa"
  type        = number
  nullable    = false
}

variable "desired_count" {
  description = "Quantidade desejada de tarefas em execucao"
  type        = number
  nullable    = false
}