# State is stored locally until you create a state bucket. For team use, create
# an S3 bucket (versioning on, public access blocked), then uncomment the block
# below and run `terraform init -migrate-state`.
#
# use_lockfile gives native S3 state locking (Terraform >= 1.10), so no DynamoDB
# lock table is needed.
#
# terraform {
#   backend "s3" {
#     bucket       = "<your-state-bucket>"
#     key          = "dev/terraform.tfstate"
#     region       = "us-east-1"
#     encrypt      = true
#     use_lockfile = true
#   }
# }
