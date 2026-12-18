output "vpc_id" {
  description = "Identificador da VPC criada pelo modulo"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "Identificadores das subnets publicas"
  value       = [for subnet in aws_subnet.public : subnet.id]

  depends_on = [
    aws_route.public_internet,
    aws_route_table_association.public
  ]
}

output "private_subnet_ids" {
  description = "Identificadores das subnets privadas"
  value       = [for subnet in aws_subnet.private : subnet.id]

  depends_on = [
    aws_route.private_internet,
    aws_route_table_association.private,
    aws_vpc_endpoint.s3
  ]
}

output "isolated_subnet_ids" {
  description = "Identificadores das subnets isoladas"
  value       = [for subnet in aws_subnet.isolated : subnet.id]

  depends_on = [
    aws_route_table_association.isolated
  ]
}

output "s3_prefix_list_id" {
  description = "Identificador da prefix list do endpoint S3"
  value       = aws_vpc_endpoint.s3.prefix_list_id
}