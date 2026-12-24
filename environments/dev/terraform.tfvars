# Dev environment values. Do not put secrets in this file.

project     = "infra"
environment = "dev"
aws_region  = "us-east-1"

# aws_profile         = "dev"
# allowed_account_ids = ["123456789012"]

# Leave null to use the default VPC, or set your own.
# vpc_id    = "vpc-xxxxxxxx"
# subnet_id = "subnet-xxxxxxxx"

create_ec2        = true
ec2_instance_type = "t4g.micro"

# Check what your account offers:
#   aws bedrock list-inference-profiles --region us-east-1 \
#     --query 'inferenceProfileSummaries[].inferenceProfileId'
bedrock_model_ids  = ["us.anthropic.claude-sonnet-4-6"]
bedrock_max_tokens = 1024
create_guardrail   = false

lambda_timeout = 60
