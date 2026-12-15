variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos de rede"
  type        = string
  nullable    = false
}

variable "vpc_cidr" {
  description = "Bloco CIDR IPv4 da VPC"
  type        = string
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "O CIDR da VPC deve ser um bloco IPv4 válido"
  }
}

variable "public_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets publicas"
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.public_subnet_cidrs) >= 2 &&
      alltrue([
        for cidr in var.public_subnet_cidrs : can(cidrnetmask(cidr))
      ])
    )
    error_message = "Informe pelo menos dois blocos CIDR IPv4 válidos para as subnets públicas"
  }
}

variable "private_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets privadas"
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.private_subnet_cidrs) >= 2 &&
      alltrue([
        for cidr in var.private_subnet_cidrs : can(cidrnetmask(cidr))
      ])
    )
    error_message = "Informe pelo menos dois blocos CIDR IPv4 válidos para as subnets privadas"
  }
}

variable "isolated_subnet_cidrs" {
  description = "Blocos CIDR IPv4 das subnets isoladas"
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.isolated_subnet_cidrs) >= 2 &&
      alltrue([
        for cidr in var.isolated_subnet_cidrs : can(cidrnetmask(cidr))
      ])
    )
    error_message = "Informe pelo menos dois blocos CIDR IPv4 válidos para as subnets isoladas"
  }
}

variable "availability_zones" {
  description = "Zonas de disponibilidade utilizadas pelas subnets"
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.availability_zones) == length(var.public_subnet_cidrs) &&
      length(var.availability_zones) == length(var.private_subnet_cidrs) &&
      length(var.availability_zones) == length(var.isolated_subnet_cidrs) &&
      length(distinct(var.availability_zones)) == length(var.availability_zones)
    )
    error_message = "Cada camada de subnets deve possuir uma subnet por zona de disponibilidade distinta"
  }
}