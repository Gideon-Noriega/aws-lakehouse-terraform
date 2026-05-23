terraform {
  backend "s3" {
    bucket         = "lakehouse-terraform-state-dev"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "lakehouse-terraform-locks-dev"
    encrypt        = true
  }
}
