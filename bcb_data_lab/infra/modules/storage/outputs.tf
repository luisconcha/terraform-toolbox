output "bucket_name" {
  description = "Nome do bucket S3 da camada Bronze"
  value       = aws_s3_bucket.bronze.id
}

output "bucket_arn" {
  description = "ARN do bucket S3 da camada Bronze"
  value       = aws_s3_bucket.bronze.arn
}