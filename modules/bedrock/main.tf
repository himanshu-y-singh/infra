data "aws_partition" "current" {}
data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

locals {
  partition  = data.aws_partition.current.partition
  region     = data.aws_region.current.region
  account_id = data.aws_caller_identity.current.account_id

  # A cross-region inference profile ID is a geographic prefix plus a base model
  # ID, e.g. "us.anthropic.claude-sonnet-4-6". Anything else is a base model ID.
  profile_regex = "^(${join("|", var.inference_profile_prefixes)})\\.(.+)$"

  models = {
    for id in var.model_ids : id => {
      is_profile = can(regex(local.profile_regex, id))
      prefix     = try(regex(local.profile_regex, id)[0], null)
      base_id    = try(regex(local.profile_regex, id)[1], id)
    }
  }

  # IAM resources a caller needs for each model:
  # - inference profile: the profile ARN, plus the foundation model in every
  #   region the profile can route to (wildcard region). Global profiles also
  #   need the region-less foundation model ARN.
  # - base model: the foundation model ARN in this region.
  model_resource_arns = distinct(flatten([
    for id, m in local.models : m.is_profile ? concat(
      [
        "arn:${local.partition}:bedrock:${local.region}:${local.account_id}:inference-profile/${id}",
        "arn:${local.partition}:bedrock:*::foundation-model/${m.base_id}",
      ],
      m.prefix == "global" ? ["arn:${local.partition}:bedrock:::foundation-model/${m.base_id}"] : [],
      ) : [
      "arn:${local.partition}:bedrock:${local.region}::foundation-model/${id}",
    ]
  ]))
}

# --- Invoke policy ----------------------------------------------------------------
# Attach this to any role (Lambda, EC2) that calls Converse / InvokeModel.

data "aws_iam_policy_document" "invoke" {
  statement {
    sid = "InvokeAllowedModels"
    actions = [
      "bedrock:InvokeModel", # also covers the Converse API
      "bedrock:InvokeModelWithResponseStream", # also covers ConverseStream
    ]
    resources = local.model_resource_arns
  }

  dynamic "statement" {
    for_each = var.create_guardrail ? [1] : []
    content {
      sid       = "ApplyGuardrail"
      actions   = ["bedrock:ApplyGuardrail"]
      resources = [aws_bedrock_guardrail.this[0].guardrail_arn]
    }
  }
}

resource "aws_iam_policy" "invoke" {
  name_prefix = "${var.name}-bedrock-invoke-"
  description = "Invoke the approved Bedrock models for ${var.name}"
  policy      = data.aws_iam_policy_document.invoke.json
  tags        = var.tags
}

# --- Optional guardrail -------------------------------------------------------------

resource "aws_bedrock_guardrail" "this" {
  count = var.create_guardrail ? 1 : 0

  name                      = "${var.name}-guardrail"
  description               = "Content guardrail for ${var.name}"
  blocked_input_messaging   = var.guardrail_blocked_input_message
  blocked_outputs_messaging = var.guardrail_blocked_output_message

  content_policy_config {
    dynamic "filters_config" {
      for_each = var.guardrail_content_filters
      content {
        type            = filters_config.key
        input_strength  = filters_config.value.input_strength
        output_strength = filters_config.value.output_strength
      }
    }
  }

  dynamic "sensitive_information_policy_config" {
    for_each = length(var.guardrail_pii_entities) > 0 ? [1] : []
    content {
      dynamic "pii_entities_config" {
        for_each = var.guardrail_pii_entities
        content {
          type   = pii_entities_config.key
          action = pii_entities_config.value
        }
      }
    }
  }

  word_policy_config {
    managed_word_lists_config {
      type = "PROFANITY"
    }
  }

  tags = var.tags
}

# Immutable, numbered snapshot of the guardrail to reference from application code.
resource "aws_bedrock_guardrail_version" "this" {
  count = var.create_guardrail ? 1 : 0

  guardrail_arn = aws_bedrock_guardrail.this[0].guardrail_arn
  description   = "Managed by Terraform"
  skip_destroy  = true
}

# --- Optional model invocation logging ----------------------------------------------
# This is a single account-wide setting per region: enable it in one stack only.

resource "aws_cloudwatch_log_group" "invocations" {
  count = var.enable_invocation_logging ? 1 : 0

  name              = "/aws/bedrock/${var.name}/model-invocations"
  retention_in_days = var.invocation_log_retention_days
  kms_key_id        = var.invocation_log_kms_key_arn
  tags              = var.tags
}

data "aws_iam_policy_document" "logging_assume" {
  count = var.enable_invocation_logging ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["bedrock.amazonaws.com"]
    }

    # Confused-deputy protection: only Bedrock acting for this account.
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [local.account_id]
    }

    condition {
      test     = "ArnLike"
      variable = "aws:SourceArn"
      values   = ["arn:${local.partition}:bedrock:${local.region}:${local.account_id}:*"]
    }
  }
}

resource "aws_iam_role" "logging" {
  count = var.enable_invocation_logging ? 1 : 0

  name_prefix        = "${var.name}-bedrock-logs-"
  assume_role_policy = data.aws_iam_policy_document.logging_assume[0].json
  tags               = var.tags
}

data "aws_iam_policy_document" "logging" {
  count = var.enable_invocation_logging ? 1 : 0

  statement {
    actions   = ["logs:CreateLogStream", "logs:PutLogEvents"]
    resources = ["${aws_cloudwatch_log_group.invocations[0].arn}:log-stream:*"]
  }
}

resource "aws_iam_role_policy" "logging" {
  count = var.enable_invocation_logging ? 1 : 0

  name   = "write-invocation-logs"
  role   = aws_iam_role.logging[0].id
  policy = data.aws_iam_policy_document.logging[0].json
}

resource "aws_bedrock_model_invocation_logging_configuration" "this" {
  count = var.enable_invocation_logging ? 1 : 0

  logging_config {
    text_data_delivery_enabled      = true
    image_data_delivery_enabled     = false
    embedding_data_delivery_enabled = false

    cloudwatch_config {
      log_group_name = aws_cloudwatch_log_group.invocations[0].name
      role_arn       = aws_iam_role.logging[0].arn
    }
  }

  depends_on = [aws_iam_role_policy.logging]
}
