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
  description = "Blocos CIDR IPv4 das subnets publicas."
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.public_subnet_cidrs) >= 2 &&
      alltrue([
        for cidr in var.public_subnet_cidrs : can(cidrnetmask(cidr))
      ])
    )
    error_message = "Informe pelo menos dois blocos CIDR IPv4 validos"
  }
}

variable "availability_zones" {
  description = "Zonas de disponibilidade utilizadas pelas subnets publicas."
  type        = list(string)
  nullable    = false

  validation {
    condition = (
      length(var.availability_zones) == length(var.public_subnet_cidrs) &&
      length(distinct(var.availability_zones)) == length(var.availability_zones)
    )
    error_message = "Cada subnet publica deve possuir uma zona de disponibilidade distinta."
  }
}