output "certificate_arn" {
  description = "ARN do certificado ACM validado"
  value       = aws_acm_certificate_validation.main.certificate_arn
}

output "domain_validation_options" {
  description = "Registros DNS necessarios para validar o certificado"
  value       = aws_acm_certificate.main.domain_validation_options
}