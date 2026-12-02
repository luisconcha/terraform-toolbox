output "alb_security_group_id" {
  description = "Identificador do Security Group do ALB"
  value       = aws_security_group.alb.id

  depends_on = [
    aws_vpc_security_group_ingress_rule.alb_http,
    aws_vpc_security_group_egress_rule.alb_to_ecs
  ]
}

output "ecs_security_group_id" {
  description = "Identificador do Security Group do ECS"
  value       = aws_security_group.ecs.id

  depends_on = [
    aws_vpc_security_group_ingress_rule.ecs_from_alb,
    aws_vpc_security_group_egress_rule.ecs_outbound
  ]
}