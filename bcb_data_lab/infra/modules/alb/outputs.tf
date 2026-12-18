output "alb_arn" {
  description = "ARN do Application Load Balancer"
  value       = aws_lb.main.arn
}

output "alb_dns_name" {
  description = "Nome DNS publico do Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "target_group_arn" {
  description = "ARN do Target Group da aplicacao"
  value       = aws_lb_target_group.main.arn

  depends_on = [
    aws_lb_listener.https
  ]
}

output "http_listener_arn" {
  description = "ARN do Listener HTTP"
  value       = aws_lb_listener.http.arn
}

output "https_listener_arn" {
  description = "ARN do Listener HTTPS"
  value       = aws_lb_listener.https.arn
}