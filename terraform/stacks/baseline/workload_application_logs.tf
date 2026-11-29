module "workload_application_logs" {
  source = "../../modules/workload_application_logs"

  providers = {
    aws.workload = aws.workload
  }

  name_prefix             = var.name_prefix
  tags                    = var.tags
  log_archive_bucket_arn  = module.logging.log_archive_bucket_arn
  log_archive_kms_key_arn = module.kms.kms_key_arns["logs"]
}

output "workload_application_log_shipper_role_arn" {
  description = "Attach to Fluent Bit or application tasks that ship logs to the archive bucket."
  value       = module.workload_application_logs.shipper_role_arn
}