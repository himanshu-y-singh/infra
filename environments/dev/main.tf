locals {
  name_prefix = "${var.project}-${var.environment}"

  common_tags = merge({
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }, var.extra_tags)
}

# --- Network lookup ---------------------------------------------------------------
# Dev uses the default VPC unless a VPC and subnet are given.

data "aws_vpc" "default" {
  count   = var.create_ec2 && var.vpc_id == null ? 1 : 0
  default = true
}

data "aws_subnets" "default" {
  count = var.create_ec2 && var.subnet_id == null ? 1 : 0

  filter {
    name   = "vpc-id"
    values = [coalesce(var.vpc_id, try(data.aws_vpc.default[0].id, null))]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

locals {
  vpc_id    = var.create_ec2 ? coalesce(var.vpc_id, try(data.aws_vpc.default[0].id, null)) : null
  subnet_id = var.create_ec2 ? coalesce(var.subnet_id, try(sort(data.aws_subnets.default[0].ids)[0], null)) : null
}

# --- SQS --------------------------------------------------------------------------

module "jobs_queue" {
  source = "../../modules/sqs"

  name = "${local.name_prefix}-jobs"

  # AWS recommends at least 6x the consumer Lambda's timeout.
  visibility_timeout_seconds = var.lambda_timeout * 6
  max_receive_count          = 3

  tags = local.common_tags
}

# --- Bedrock ----------------------------------------------------------------------

module "bedrock" {
  source = "../../modules/bedrock"

  name             = local.name_prefix
  model_ids        = var.bedrock_model_ids
  create_guardrail = var.create_guardrail

  tags = local.common_tags
}

# --- Lambda -----------------------------------------------------------------------
# Reads jobs from the queue and sends each one to Bedrock.

module "queue_processor" {
  source = "../../modules/lambda"

  function_name = "${local.name_prefix}-queue-processor"
  description   = "Processes jobs from SQS with Amazon Bedrock"
  source_dir    = "${path.root}/../../src/lambdas/queue_processor"
  handler       = "handler.lambda_handler"
  runtime       = "python3.13"
  architecture  = "arm64"
  memory_size   = 256
  timeout       = var.lambda_timeout

  environment_variables = merge(
    {
      BEDROCK_MODEL_ID   = var.bedrock_model_ids[0]
      BEDROCK_MAX_TOKENS = tostring(var.bedrock_max_tokens)
      LOG_LEVEL          = "INFO"
    },
    var.create_guardrail ? tomap({
      GUARDRAIL_ID      = module.bedrock.guardrail_id
      GUARDRAIL_VERSION = module.bedrock.guardrail_version
    }) : tomap({}),
  )

  policy_arns = {
    bedrock = module.bedrock.invoke_policy_arn
  }

  sqs_trigger = {
    queue_arn  = module.jobs_queue.queue_arn
    batch_size = 5
  }

  tags = local.common_tags
}

# --- EC2 --------------------------------------------------------------------------

module "dev_vm" {
  source = "../../modules/ec2"
  count  = var.create_ec2 ? 1 : 0

  name          = "${local.name_prefix}-vm"
  vpc_id        = local.vpc_id
  subnet_id     = local.subnet_id
  instance_type = var.ec2_instance_type

  # Graviton (arm64) AMI to match the t4g instance type.
  ami_ssm_parameter = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"

  # The VM may also call Bedrock (e.g. for testing from a shell).
  policy_arns = {
    bedrock = module.bedrock.invoke_policy_arn
  }

  tags = local.common_tags
}
