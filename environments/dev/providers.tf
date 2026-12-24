provider "aws" {
  region = var.aws_region

  # Optional: pin to a named AWS CLI profile. Null uses the default credential chain.
  profile = var.aws_profile

  # Guard against applying dev to the wrong account.
  allowed_account_ids = length(var.allowed_account_ids) > 0 ? var.allowed_account_ids : null

  # Tags added to every resource that supports them.
  default_tags {
    tags = local.common_tags
  }
}
