# descoberta e identificação dos arquivos da aplicação web
locals {
  web_files = fileset(var.web_source_dir, "**")

  web_file_hashes = {
    for file in local.web_files :
    file => filesha256("${var.web_source_dir}/${file}")
  }

  web_content_hash = sha256(jsonencode(local.web_file_hashes))

  mime_types = {
    html  = "text/html; charset=utf-8"
    css   = "text/css; charset=utf-8"
    js    = "application/javascript; charset=utf-8"
    json  = "application/json"
    svg   = "image/svg+xml"
    png   = "image/png"
    jpg   = "image/jpeg"
    jpeg  = "image/jpeg"
    webp  = "image/webp"
    ico   = "image/x-icon"
    txt   = "text/plain; charset=utf-8"
    woff  = "font/woff"
    woff2 = "font/woff2"
  }
}

# bucket S3 privado
resource "aws_s3_bucket" "main" {
  bucket        = var.bucket_name
  force_destroy = false

  tags = {
    Name = var.bucket_name
  }
}

# bloqueio de acesso público
resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# criptografia em repouso
resource "aws_s3_bucket_server_side_encryption_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# arquivo de configuração da aplicação
resource "aws_s3_object" "config" {
  bucket       = aws_s3_bucket.main.id
  key          = var.config_object_key
  source       = var.config_source_file
  source_hash  = filemd5(var.config_source_file)
  content_type = "text/plain"

  depends_on = [
    aws_s3_bucket_public_access_block.main,
    aws_s3_bucket_server_side_encryption_configuration.main
  ]
}

# arquivos da aplicação web
resource "aws_s3_object" "web" {
  for_each = local.web_file_hashes

  bucket      = aws_s3_bucket.main.id
  key         = "${var.web_object_prefix}${each.key}"
  source      = "${var.web_source_dir}/${each.key}"
  source_hash = each.value

  content_type = lookup(
    local.mime_types,
    lower(element(reverse(split(".", each.key)), 0)),
    "application/octet-stream"
  )

  lifecycle {
    precondition {
      condition     = "${var.web_object_prefix}${each.key}" != var.config_object_key
      error_message = "Um arquivo web está utilizando a mesma chave do arquivo de configuração. Altere o prefixo web ou a chave de configuração."
    }
  }

  depends_on = [
    aws_s3_bucket_public_access_block.main,
    aws_s3_bucket_server_side_encryption_configuration.main
  ]
}