terraform {
  backend "s3" {
    bucket         = "lakehouse-terraform-state-prod"
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "lakehouse-terraform-locks-prod"
    encrypt        = true
  }
}
