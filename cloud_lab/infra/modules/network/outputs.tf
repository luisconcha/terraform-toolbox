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