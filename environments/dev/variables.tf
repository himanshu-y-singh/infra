variable "project" {
  description = "Short project name, used as a prefix for resource names."
  type        = string
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region to deploy into."
  type        = string
}

variable "aws_profile" {
  description = "AWS CLI profile to use. Null uses the default credential chain."
  type        = string
  default     = null
}

variable "allowed_account_ids" {
  description = "If set, Terraform refuses to run against any other AWS account."
  type        = list(string)
  default     = []
}

variable "extra_tags" {
  description = "Extra tags merged into the default tags."
  type        = map(string)
  default     = {}
}

# --- Network ---------------------------------------------------------------------

variable "vpc_id" {
  description = "VPC for the EC2 instance. Null uses the account's default VPC."
  type        = string
  default     = null
}

variable "subnet_id" {
  description = "Subnet for the EC2 instance. Null picks a subnet of the default VPC."
  type        = string
  default     = null
}

# --- EC2 -------------------------------------------------------------------------

variable "create_ec2" {
  description = "Create the dev EC2 instance."
  type        = bool
  default     = true
}

variable "ec2_instance_type" {
  description = "Instance type for the dev VM."
  type        = string
  default     = "t4g.micro"
}

# --- Lambda / Bedrock ------------------------------------------------------------

variable "bedrock_model_ids" {
  description = "Bedrock model or inference profile IDs the Lambda may call. The first one is the default model."
  type        = list(string)
}

variable "bedrock_max_tokens" {
  description = "maxTokens sent with every Converse call (always set it explicitly)."
  type        = number
  default     = 1024
}

variable "create_guardrail" {
  description = "Create a Bedrock guardrail and apply it to the Lambda's calls."
  type        = bool
  default     = false
}

variable "lambda_timeout" {
  description = "Lambda timeout in seconds. The queue visibility timeout is set to 6x this."
  type        = number
  default     = 60
}
