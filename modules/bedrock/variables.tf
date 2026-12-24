variable "name" {
  description = "Prefix for the resources this module creates."
  type        = string
}

variable "model_ids" {
  description = <<-EOT
    Models callers may invoke: base model IDs (anthropic.claude-...) or
    cross-region inference profile IDs (us.anthropic.claude-...). List what your
    account offers with `aws bedrock list-inference-profiles`.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.model_ids) > 0
    error_message = "Give at least one model ID."
  }
}

variable "inference_profile_prefixes" {
  description = "ID prefixes that mark a system-defined cross-region inference profile."
  type        = list(string)
  default     = ["us", "us-gov", "eu", "apac", "jp", "au", "ca", "global"]
}

# --- Guardrail ---------------------------------------------------------------------

variable "create_guardrail" {
  description = "Create a Bedrock guardrail and allow callers to apply it."
  type        = bool
  default     = false
}

variable "guardrail_blocked_input_message" {
  description = "Message returned when the guardrail blocks a prompt."
  type        = string
  default     = "Sorry, I can't help with that request."
}

variable "guardrail_blocked_output_message" {
  description = "Message returned when the guardrail blocks a model response."
  type        = string
  default     = "Sorry, I can't provide that response."
}

variable "guardrail_content_filters" {
  description = "Content filters keyed by type (HATE, INSULTS, SEXUAL, VIOLENCE, MISCONDUCT, PROMPT_ATTACK), with NONE/LOW/MEDIUM/HIGH strengths."
  type = map(object({
    input_strength  = string
    output_strength = string
  }))
  default = {
    HATE          = { input_strength = "HIGH", output_strength = "HIGH" }
    INSULTS       = { input_strength = "HIGH", output_strength = "HIGH" }
    SEXUAL        = { input_strength = "HIGH", output_strength = "HIGH" }
    VIOLENCE      = { input_strength = "HIGH", output_strength = "HIGH" }
    MISCONDUCT    = { input_strength = "HIGH", output_strength = "HIGH" }
    PROMPT_ATTACK = { input_strength = "HIGH", output_strength = "NONE" } # output must be NONE
  }
}

variable "guardrail_pii_entities" {
  description = "PII entity type => action (BLOCK or ANONYMIZE), e.g. { EMAIL = \"ANONYMIZE\" }. Empty disables PII filtering."
  type        = map(string)
  default     = {}
}

# --- Invocation logging --------------------------------------------------------------

variable "enable_invocation_logging" {
  description = "Log every model call to CloudWatch. Account-wide per region, so enable it in one stack only. Logs contain full prompts and responses."
  type        = bool
  default     = false
}

variable "invocation_log_retention_days" {
  description = "Retention for the invocation log group."
  type        = number
  default     = 30
}

variable "invocation_log_kms_key_arn" {
  description = "Optional KMS key to encrypt invocation logs (recommended if prompts may hold PII)."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to every resource in this module."
  type        = map(string)
  default     = {}
}
