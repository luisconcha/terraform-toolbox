#------------------------------------------------
# Certificado TLS com AWS Certificate Manager
#------------------------------------------------
resource "aws_acm_certificate" "main" {
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${var.name_prefix}-certificate"
  }
}

#------------------------------------------------
# Validacao do certificado TLS
#------------------------------------------------
resource "aws_acm_certificate_validation" "main" {
  certificate_arn = aws_acm_certificate.main.arn

  validation_record_fqdns = [
    for record in aws_acm_certificate.main.domain_validation_options :
    record.resource_record_name
  ]
}