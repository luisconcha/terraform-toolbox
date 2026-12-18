variable "name_prefix" {
  type     = string
  nullable = false
}

variable "scheduler_group_name" {
  type     = string
  nullable = false
}

variable "scheduler_role_arn" {
  type     = string
  nullable = false
}

variable "ecs_cluster_arn" {
  type     = string
  nullable = false
}

variable "etl_task_definition_arn" {
  type     = string
  nullable = false
}

variable "private_subnet_ids" {
  type     = list(string)
  nullable = false
}

variable "etl_security_group_id" {
  type     = string
  nullable = false
}

variable "schedule_expression" {
  type     = string
  nullable = false
}

variable "schedule_timezone" {
  type     = string
  nullable = false
}

variable "schedule_enabled" {
  type     = bool
  default  = false
  nullable = false
}