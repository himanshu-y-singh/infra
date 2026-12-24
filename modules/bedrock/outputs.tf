output "invoke_policy_arn" {
  description = "ARN of the IAM policy that allows invoking the configured models. Attach it to caller roles."
  value       = aws_iam_policy.invoke.arn
}

output "model_resource_arns" {
  description = "Resource ARNs the invoke policy grants (useful for debugging AccessDenied)."
  value       = local.model_resource_arns
}

output "guardrail_id" {
  description = "Guardrail ID, or null when no guardrail was created."
  value       = try(aws_bedrock_guardrail.this[0].guardrail_id, null)
}

output "guardrail_arn" {
  description = "Guardrail ARN, or null when no guardrail was created."
  value       = try(aws_bedrock_guardrail.this[0].guardrail_arn, null)
}

output "guardrail_version" {
  description = "Published guardrail version, or null when no guardrail was created."
  value       = try(aws_bedrock_guardrail_version.this[0].version, null)
}

output "invocation_log_group_name" {
  description = "CloudWatch log group for model invocation logs, or null when disabled."
  value       = try(aws_cloudwatch_log_group.invocations[0].name, null)
}
