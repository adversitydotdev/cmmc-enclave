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

variable "log_archive_bucket_arn" {
  description = "ARN of the Object Lock log archive bucket."
  type        = string
}

variable "log_archive_kms_key_arn" {
  description = "Logs CMK in log_archive used for SSE-KMS on archived application logs."
  type        = string
}