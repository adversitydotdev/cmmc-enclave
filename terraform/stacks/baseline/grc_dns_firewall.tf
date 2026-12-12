variable "grc_dns_firewall_action" {
  description = "Catch-all action for DNS queries outside the allow list: ALERT (default) or BLOCK."
  type        = string
  default     = "ALERT"

  validation {
    condition     = contains(["ALERT", "BLOCK"], var.grc_dns_firewall_action)
    error_message = "grc_dns_firewall_action must be ALERT or BLOCK."
  }
}

# From each enabled integration's manifest.yaml egress list (fathom-aws, fathom-github, fathom-okta).
# When you add an integration, merge its manifest egress entries here and in terraform.tfvars.example.
variable "grc_dns_firewall_integration_egress_domains" {
  description = "DNS suffixes and hostnames declared under egress in enabled Fathom integration manifests."
  type        = list(string)
  default = [
    "*.amazonaws.com",
    "api.github.com",
    "*.okta.com",
  ]
}

variable "grc_dns_firewall_extra_allowed_domains" {
  description = "Extra allowed DNS names (tenant-specific hosts from integration config, staging endpoints)."
  type        = list(string)
  default     = []
}

variable "grc_dns_firewall_include_github_library" {
  description = "Allow github.com and raw.githubusercontent.com for Fathom library pulls at runtime."
  type        = bool
  default     = true
}

variable "grc_dns_firewall_log_retention_days" {
  description = "CloudWatch retention for Resolver query logs in grc before archive shipping."
  type        = number
  default     = 365
}

locals {
  grc_dns_firewall_oidc_domains = var.fathom_oidc_issuer != "" ? [
    replace(replace(var.fathom_oidc_issuer, "https://", ""), "http://", ""),
  ] : []
}

module "grc_dns_firewall" {
  source = "../../modules/grc_dns_firewall"
  providers = {
    aws = aws.grc
  }

  name_prefix = var.name_prefix
  tags        = var.tags
  vpc_id      = module.fathom.vpc_id

  action                     = var.grc_dns_firewall_action
  integration_egress_domains = var.grc_dns_firewall_integration_egress_domains
  extra_allowed_domains      = var.grc_dns_firewall_extra_allowed_domains
  include_github_library     = var.grc_dns_firewall_include_github_library
  oidc_domains               = local.grc_dns_firewall_oidc_domains
  kms_key_arn                = module.kms.kms_key_arns["grc"]
  log_retention_days         = var.grc_dns_firewall_log_retention_days
  log_destination_arn        = module.logging.grc_log_destination_arn
}

output "grc_dns_firewall_rule_group_id" {
  description = "Route 53 Resolver DNS Firewall rule group on the grc VPC."
  value       = module.grc_dns_firewall.firewall_rule_group_id
}

output "grc_dns_firewall_action" {
  description = "Effective catch-all DNS Firewall action."
  value       = module.grc_dns_firewall.action
}