variable "name" {
  description = "Queue name, without the .fifo suffix (added automatically for FIFO queues)."
  type        = string
}

variable "fifo_queue" {
  description = "Create a FIFO queue instead of a standard queue."
  type        = bool
  default     = false
}

variable "content_based_deduplication" {
  description = "FIFO only: deduplicate messages by a hash of their body."
  type        = bool
  default     = true
}

variable "visibility_timeout_seconds" {
  description = "How long a received message stays hidden. Set to at least 6x the timeout of any Lambda consuming the queue."
  type        = number
  default     = 30

  validation {
    condition     = var.visibility_timeout_seconds >= 0 && var.visibility_timeout_seconds <= 43200
    error_message = "visibility_timeout_seconds must be between 0 and 43200."
  }
}

variable "message_retention_seconds" {
  description = "How long SQS keeps an unconsumed message (60 to 1209600)."
  type        = number
  default     = 345600 # 4 days
}

variable "max_message_size" {
  description = "Maximum message size in bytes (1024 to 1048576)."
  type        = number
  default     = 262144 # 256 KiB
}

variable "delay_seconds" {
  description = "Delay before a new message becomes visible (0 to 900)."
  type        = number
  default     = 0
}

variable "receive_wait_time_seconds" {
  description = "Long-polling wait time (0 to 20). Long polling lowers cost and empty receives."
  type        = number
  default     = 20
}

variable "create_dlq" {
  description = "Create a dead-letter queue and attach it with a redrive policy."
  type        = bool
  default     = true
}

variable "max_receive_count" {
  description = "Receives before a message is moved to the DLQ."
  type        = number
  default     = 5
}

variable "dlq_message_retention_seconds" {
  description = "Retention for the DLQ; longer than the main queue so failures can be inspected."
  type        = number
  default     = 1209600 # 14 days
}

variable "kms_master_key_id" {
  description = "Customer KMS key ID/ARN for encryption. Null uses SQS-managed encryption (SSE-SQS)."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
