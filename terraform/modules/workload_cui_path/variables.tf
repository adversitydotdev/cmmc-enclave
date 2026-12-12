variable "kms_key_arn" {
  description = "Workload CMK for CloudWatch Logs and Session Manager encryption (workload_data key)."
  type        = string
}

variable "name_prefix" {
  description = "Prefix for resource names."
  type        = string
  default     = "enclave"
}

variable "tags" {
  description = "Tags applied to every taggable resource."
  type        = map(string)
  default     = {}
}

variable "application_log_group_names" {
  description = <<-EOT
    CloudWatch log groups that receive a data protection masking backstop (SCOPE section 9, item 15).
  Do not ship application logs here; use workload_application_logs and docs/runbook/workload.md (#62).
  Infrastructure and metadata log groups are out of scope. Add names only when a writer might
  still target CloudWatch by mistake.
  EOT
  type        = list(string)

  validation {
    condition     = length(var.application_log_group_names) > 0
    error_message = "application_log_group_names must name at least one workload application log group."
  }
}

variable "session_idle_timeout_minutes" {
  description = "Session Manager idle timeout for non-CUI hosts (3.1.11, 3.13.9)."
  type        = number
  default     = 20

  validation {
    condition     = var.session_idle_timeout_minutes >= 1 && var.session_idle_timeout_minutes <= 60
    error_message = "session_idle_timeout_minutes must be between 1 and 60."
  }
}

variable "session_log_group_name" {
  description = "CloudWatch log group for Session Manager session transcripts on non-CUI hosts."
  type        = string
  default     = null
}