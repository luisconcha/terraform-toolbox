# Security Group do ALB
resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-sg-alb"
  description = "Controla o acesso ao Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-sg-alb"
  }
}

# security Group do ECS
resource "aws_security_group" "ecs" {
  name        = "${var.name_prefix}-sg-ecs"
  description = "Controla o acesso aos containers ECS"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-sg-ecs"
  }
}

# ALB: entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "Permite acesso HTTP ao ALB"

  cidr_ipv4   = var.allowed_ingress_cidr
  ip_protocol = "tcp"
  from_port   = var.alb_port
  to_port     = var.alb_port
}

# ALB: saida para os containers
resource "aws_vpc_security_group_egress_rule" "alb_to_ecs" {
  security_group_id = aws_security_group.alb.id
  description       = "Permite comunicacao do ALB com o ECS"

  referenced_security_group_id = aws_security_group.ecs.id
  ip_protocol                  = "tcp"
  from_port                    = var.container_port
  to_port                      = var.container_port
}


# ECS: entrada exclusivamente pelo ALB
resource "aws_vpc_security_group_ingress_rule" "ecs_from_alb" {
  security_group_id = aws_security_group.ecs.id
  description       = "Permite acesso aos containers pelo ALB"

  referenced_security_group_id = aws_security_group.alb.id
  ip_protocol                  = "tcp"
  from_port                    = var.container_port
  to_port                      = var.container_port
}

# ECS: saida para os serviços externos
resource "aws_vpc_security_group_egress_rule" "ecs_outbound" {
  security_group_id = aws_security_group.ecs.id
  description       = "Permite comunicacao com servicos externos"

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}