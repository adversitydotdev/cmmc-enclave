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

variable "vpc_id" {
  description = "grc VPC id (Fathom stack)."
  type        = string
}

variable "action" {
  description = "Action on DNS queries that do not match the allow list: ALERT (log only) or BLOCK (do not resolve)."
  type        = string
  default     = "ALERT"

  validation {
    condition     = contains(["ALERT", "BLOCK"], var.action)
    error_message = "action must be ALERT or BLOCK."
  }
}

variable "integration_egress_domains" {
  description = "DNS names and suffixes from each enabled integration manifest.yaml egress list."
  type        = list(string)
  default     = []
}

variable "extra_allowed_domains" {
  description = "Additional allowed DNS names (tenant-specific integration config, one-off hosts)."
  type        = list(string)
  default     = []
}

variable "include_github_library" {
  description = "Allow github.com and raw.githubusercontent.com when Fathom pulls the pinned ogrl-library at runtime."
  type        = bool
  default     = true
}

variable "oidc_domains" {
  description = "DNS names from the OIDC issuer and related sign-in endpoints (for example accounts.google.com)."
  type        = list(string)
  default     = []
}

variable "kms_key_arn" {
  description = "grc CMK for the Route 53 Resolver query log CloudWatch log group."
  type        = string
}

variable "log_retention_days" {
  description = "CloudWatch Logs retention for Resolver query logs in grc."
  type        = number
  default     = 365

  validation {
    condition     = var.log_retention_days >= 1
    error_message = "log_retention_days must be at least 1."
  }
}

variable "log_destination_arn" {
  description = "Cross-account CloudWatch log destination ARN (log archive). Empty keeps logs in grc only."
  type        = string
  default     = ""
}