# identificação da conta AWS
data "aws_caller_identity" "current" {}

# partição AWS
data "aws_partition" "current" {}