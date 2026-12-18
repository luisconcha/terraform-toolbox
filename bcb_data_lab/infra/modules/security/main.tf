#---------------------------
# Security Groups
#---------------------------

resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-alb-sg"
  description = "Security Group do Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-alb-sg"
  }
}

resource "aws_security_group" "web" {
  name        = "${var.name_prefix}-web-sg"
  description = "Security Group da task Web API"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-web-sg"
  }
}

resource "aws_security_group" "etl" {
  name        = "${var.name_prefix}-etl-sg"
  description = "Security Group da task ETL"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-etl-sg"
  }
}

resource "aws_security_group" "migration" {
  name        = "${var.name_prefix}-migration-sg"
  description = "Security Group da task Migration"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-migration-sg"
  }
}

resource "aws_security_group" "rds" {
  name        = "${var.name_prefix}-rds-sg"
  description = "Security Group do RDS PostgreSQL"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.name_prefix}-rds-sg"
  }
}

#---------------------------
# regras de entrada
#---------------------------

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTP do IPv4 autorizado"
  cidr_ipv4         = var.allowed_ipv4_cidr
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS do IPv4 autorizado"
  cidr_ipv4         = var.allowed_ipv4_cidr
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_ingress_rule" "web_http" {
  security_group_id            = aws_security_group.web.id
  description                  = "HTTP originado do ALB"
  referenced_security_group_id = aws_security_group.alb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

resource "aws_vpc_security_group_ingress_rule" "rds_web" {
  security_group_id            = aws_security_group.rds.id
  description                  = "PostgreSQL originado da task Web API"
  referenced_security_group_id = aws_security_group.web.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_ingress_rule" "rds_etl" {
  security_group_id            = aws_security_group.rds.id
  description                  = "PostgreSQL originado da task ETL"
  referenced_security_group_id = aws_security_group.etl.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_ingress_rule" "rds_migration" {
  security_group_id            = aws_security_group.rds.id
  description                  = "PostgreSQL originado da task Migration"
  referenced_security_group_id = aws_security_group.migration.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

#---------------------------
# regras de saída
#---------------------------

resource "aws_vpc_security_group_egress_rule" "alb_web" {
  security_group_id            = aws_security_group.alb.id
  description                  = "HTTP destinado a task Web API"
  referenced_security_group_id = aws_security_group.web.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}

resource "aws_vpc_security_group_egress_rule" "web_rds" {
  security_group_id            = aws_security_group.web.id
  description                  = "PostgreSQL destinado ao RDS"
  referenced_security_group_id = aws_security_group.rds.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_egress_rule" "web_https" {
  security_group_id = aws_security_group.web.id
  description       = "HTTPS destinado a servicos externos"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "etl_rds" {
  security_group_id            = aws_security_group.etl.id
  description                  = "PostgreSQL destinado ao RDS"
  referenced_security_group_id = aws_security_group.rds.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_egress_rule" "etl_https" {
  security_group_id = aws_security_group.etl.id
  description       = "HTTPS destinado a servicos externos"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "migration_rds" {
  security_group_id            = aws_security_group.migration.id
  description                  = "PostgreSQL destinado ao RDS"
  referenced_security_group_id = aws_security_group.rds.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_vpc_security_group_egress_rule" "migration_https" {
  security_group_id = aws_security_group.migration.id
  description       = "HTTPS destinado a servicos externos"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}