#--------------------------------------
# Segredo da aplicação ETL
#--------------------------------------
resource "aws_secretsmanager_secret" "etl" {
  name                    = "${var.name_prefix}-etl-secret${var.secret_name_suffix}"
  description             = "Credenciais PostgreSQL da aplicacao ETL"
  recovery_window_in_days = 0

  tags = {
    Name = "${var.name_prefix}-etl-secret${var.secret_name_suffix}"
  }
}

#--------------------------------------
# Segredo da aplicação API
#--------------------------------------
resource "aws_secretsmanager_secret" "api" {
  name                    = "${var.name_prefix}-api-secret${var.secret_name_suffix}"
  description             = "Credenciais PostgreSQL da aplicacao API"
  recovery_window_in_days = 0

  tags = {
    Name = "${var.name_prefix}-api-secret${var.secret_name_suffix}"
  }
}