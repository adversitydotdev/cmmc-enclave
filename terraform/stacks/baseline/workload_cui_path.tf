module "workload_cui_path" {
  source = "../../modules/workload_cui_path"

  providers = {
    aws.workload = aws.workload
  }

  name_prefix = var.name_prefix
  tags        = var.tags
  kms_key_arn = module.kms.kms_key_arns["workload_data"]
  application_log_group_names = [
    "/${var.name_prefix}/workload/application",
  ]
}