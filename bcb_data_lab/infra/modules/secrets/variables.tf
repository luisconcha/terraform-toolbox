variable "name_prefix" {
  description = "Prefixo utilizado na nomenclatura dos recursos"
  type        = string
  nullable    = false
}

# Utilizar sufixos como "-01", "-02" durante os ciclos de desenvolvimento
# para evitar conflitos com nomes de segredos em processo de exclusão
# Utilizar uma string vazia no deploy definitivo.
variable "secret_name_suffix" {
  description = "Sufixo opcional para a nomenclatura dos segredos"
  type        = string
  nullable    = false
}