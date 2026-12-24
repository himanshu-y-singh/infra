variable "function_name" {
  description = "Name of the Lambda function."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9-_]{1,64}$", var.function_name))
    error_message = "function_name must be 1-64 characters: letters, numbers, hyphens or underscores."
  }
}

variable "description" {
  description = "Description of the function."
  type        = string
  default     = null
}

variable "source_dir" {
  description = "Path to the folder holding the function code; it is zipped on plan/apply."
  type        = string
}

variable "handler" {
  description = "Entry point, for example handler.lambda_handler."
  type        = string
  default     = "handler.lambda_handler"
}

variable "runtime" {
  description = "Lambda runtime identifier."
  type        = string
  default     = "python3.13"
}

variable "architecture" {
  description = "arm64 (Graviton, cheaper) or x86_64."
  type        = string
  default     = "arm64"

  validation {
    condition     = contains(["arm64", "x86_64"], var.architecture)
    error_message = "architecture must be arm64 or x86_64."
  }
}

variable "memory_size" {
  description = "Memory in MB (128 to 10240). CPU scales with memory."
  type        = number
  default     = 256
}

variable "timeout" {
  description = "Timeout in seconds (max 900)."
  type        = number
  default     = 30
}

variable "reserved_concurrent_executions" {
  description = "Reserved concurrency. -1 means unreserved."
  type        = number
  default     = -1
}

variable "environment_variables" {
  description = "Environment variables passed to the function. Do not put secrets here; use Secrets Manager or SSM."
  type        = map(string)
  default     = {}
}

variable "tracing_mode" {
  description = "X-Ray tracing mode: Active, PassThrough, or null to disable."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention in days."
  type        = number
  default     = 14
}

variable "policy_arns" {
  description = "Extra IAM policies for the execution role, as a map of static key => policy ARN."
  type        = map(string)
  default     = {}
}

variable "sqs_trigger" {
  description = "Optional SQS queue that triggers the function. Null for no trigger."
  type = object({
    queue_arn                          = string
    batch_size                         = optional(number, 10)
    maximum_batching_window_in_seconds = optional(number, 0)
    maximum_concurrency                = optional(number)
    enabled                            = optional(bool, true)
  })
  default = null
}

variable "tags" {
  description = "Tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
