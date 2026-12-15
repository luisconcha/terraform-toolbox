#------------------------------------
# informações dos repositórios ECR
#------------------------------------

output "repository_names" {
  description = "Nomes dos repositorios ECR"

  value = {
    for key, repository in aws_ecr_repository.this :
    key => repository.name
  }
}

output "repository_urls" {
  description = "URLs dos repositorios ECR"

  value = {
    for key, repository in aws_ecr_repository.this :
    key => repository.repository_url
  }
}

output "repository_arns" {
  description = "ARNs dos repositorios ECR"

  value = {
    for key, repository in aws_ecr_repository.this :
    key => repository.arn
  }
}