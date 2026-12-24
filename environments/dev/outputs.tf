output "jobs_queue_url" {
  description = "Send jobs here: aws sqs send-message --queue-url <url> --message-body '{\"prompt\":\"...\"}'"
  value       = module.jobs_queue.queue_url
}

output "jobs_dlq_url" {
  description = "Dead-letter queue for jobs that failed 3 times."
  value       = module.jobs_queue.dlq_url
}

output "queue_processor_function_name" {
  description = "Name of the queue processor Lambda."
  value       = module.queue_processor.function_name
}

output "queue_processor_log_group" {
  description = "Tail with: aws logs tail <name> --follow"
  value       = module.queue_processor.log_group_name
}

output "bedrock_invoke_policy_arn" {
  description = "IAM policy that allows calling the configured Bedrock models."
  value       = module.bedrock.invoke_policy_arn
}

output "bedrock_guardrail_id" {
  description = "Guardrail ID, if one was created."
  value       = module.bedrock.guardrail_id
}

output "dev_vm_instance_id" {
  description = "Connect with: aws ssm start-session --target <id>"
  value       = try(module.dev_vm[0].instance_id, null)
}

output "dev_vm_public_ip" {
  description = "Public IP of the dev VM."
  value       = try(module.dev_vm[0].public_ip, null)
}
