#--- VPC
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}


#--- subnets publicas
# criando subnets públicas, mas desabilitando a atribuição automática de IP público (map_public_ip_on_launch)
# Isso é intencional: 
# Uma subnet é considerada pública por possuir uma rota direta para um Internet Gateway, e não pela atribuição automática de IP público
resource "aws_subnet" "public" {
  for_each = {
    for index, cidr in var.var.public_subnet_cidrs :
    cidr => var.var.availability_zones[index] 
  }

  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.key
  availability_zone       = each.value
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-public-${each.value}"
  }
}

#--- internet gateway
resource "aws_internet_gateway" "main" {
    vpc_id = aws_vpc.main.id

    tags = {
      Name = "${var.name_prefix}-igw"
    }
  
}

#--- tabela de rotas publicas
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-public-rt"
  }
}

#--- rota padrão para a internet
resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

#--- associação das subnets à tabela de rotas
resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}