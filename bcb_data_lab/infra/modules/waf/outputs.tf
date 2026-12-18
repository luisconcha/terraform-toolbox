output "web_acl_arn" {
  description = "ARN da Web ACL"
  value       = aws_wafv2_web_acl.main.arn
}

output "web_acl_id" {
  description = "Identificador da Web ACL"
  value       = aws_wafv2_web_acl.main.id
}

output "web_acl_name" {
  description = "Nome da Web ACL"
  value       = aws_wafv2_web_acl.main.name
}