variable "fathom_oidc_issuer" {
  description = "Set to https://accounts.google.com to sign in through Google Workspace."
  type        = string
  default     = "https://accounts.google.com"
}

variable "fathom_oidc_client_id" {
  description = "Google OAuth web client ID (created by hand; runbook #29)."
  type        = string
  default     = ""
}

variable "fathom_oidc_client_secret_parameter" {
  description = "SSM SecureString in grc holding the OAuth client secret."
  type        = string
  default     = "/fathom/oidc/client-secret"
}

variable "fathom_bootstrap_admin_emails" {
  description = "Workspace accounts that become Fathom administrators on first sign-in."
  type        = list(string)
  default     = []
}

variable "fathom_ref" {
  description = "Fathom commit SHA for deploy/aws/template.yaml."
  type        = string
  default     = "97192afb2939f901929111b39921cfa5a65d17cc"
}

variable "fathom_template_sha256" {
  description = "sha256 of the template at fathom_ref."
  type        = string
  default     = "1182ee0577300b3f01a3d66ede29d2a7bab7323c3a863ee7eb517ec9ed8fe311"
}

variable "fathom_enable_services" {
  description = "Start the Fathom tasks and ALB. Set true after the images are pushed and the certificate is issued."
  type        = bool
  default     = false
}

variable "fathom_certificate_arn" {
  description = "ACM certificate ARN (grc account, home region) for the Fathom domain."
  type        = string
  default     = ""
}

variable "fathom_domain_name" {
  description = "Fathom domain name (SES identity, ALB alias)."
  type        = string
  default     = ""
}

variable "fathom_hosted_zone_id" {
  description = "Route 53 hosted zone for fathom_domain_name. Empty: DNS by hand."
  type        = string
  default     = ""
}

variable "fathom_public_url" {
  description = "Fathom public origin, such as https://grc.example.com."
  type        = string
  default     = ""
}

variable "fathom_task_size" {
  description = "Fathom API task size: small, medium, large, xlarge or 2xlarge."
  type        = string
  default     = "small"
}

variable "fathom_database_instance_class" {
  description = "Fathom RDS instance class (db.t4g.*)."
  type        = string
  default     = "db.t4g.micro"
}

variable "grc_interface_endpoint_services" {
  description = "Interface VPC endpoint suffixes in the Fathom stack VPC (passed to the fathom module). Each bills per AZ-hour (about $7 per AZ per month in us-east-1). Empty disables them."
  type        = list(string)
  default     = ["sts", "kms", "logs", "ecr.api", "ecr.dkr", "secretsmanager", "ssm", "sqs"]
}

module "fathom" {
  source = "../../modules/fathom"
  providers = {
    aws = aws.grc
  }

  name_prefix     = var.name_prefix
  tier            = var.tier
  allowed_regions = var.allowed_regions
  tags            = var.tags

  fathom_ref              = var.fathom_ref
  template_sha256         = var.fathom_template_sha256
  kms_key_arn             = module.kms.kms_key_arns["grc"]
  flow_log_bucket_arn     = module.logging.log_archive_bucket_arn
  log_archive_bucket_arn  = module.logging.log_archive_bucket_arn
  enable_services         = var.fathom_enable_services
  certificate_arn         = var.fathom_certificate_arn
  domain_name             = var.fathom_domain_name
  hosted_zone_id          = var.fathom_hosted_zone_id
  public_url              = var.fathom_public_url
  task_size               = var.fathom_task_size
  database_instance_class = var.fathom_database_instance_class

  oidc_issuer                  = var.fathom_oidc_issuer
  oidc_client_id               = var.fathom_oidc_client_id
  oidc_client_secret_parameter = var.fathom_oidc_client_secret_parameter
  bootstrap_admin_emails       = var.fathom_bootstrap_admin_emails

  seed_bundle_uri = try(module.fathom_seed[0].bundle_uri, "") # fathom_seed.tf

  log_retention_days  = module.logging.cloudwatch_log_retention_days
  log_destination_arn = module.logging.fathom_log_destination_arn

  grc_interface_endpoint_services = var.grc_interface_endpoint_services
}

output "fathom_vpc_id" {
  description = "VPC created by the Fathom CloudFormation stack."
  value       = module.fathom.vpc_id
}
