output "bucket_name" {
  description = "Nome do bucket S3"
  value       = aws_s3_bucket.main.id
}

output "bucket_arn" {
  description = "ARN do bucket S3"
  value       = aws_s3_bucket.main.arn
}

output "object_arn" {
  description = "ARN do objeto de configuracao armazenado no S3"
  value       = aws_s3_object.config.arn
}

output "web_object_prefix" {
  description = "Prefixo dos objetos da aplicacao web no bucket S3"
  value       = var.web_object_prefix
}

output "web_content_hash" {
  description = "Hash SHA-256 dos caminhos e conteudos dos arquivos da aplicacao web"
  value       = local.web_content_hash

  precondition {
    condition     = contains(local.web_files, "index.html")
    error_message = "O diretório da aplicação web precisa conter um arquivo 'index.html' na raiz"
  }

  depends_on = [
    aws_s3_object.web
  ]
}