# identidade AWS autenticada
data "aws_caller_identity" "current" {}

# zonas de disponiblidad da região
data "aws_availability_zones" "available" {
  state = "available"

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}