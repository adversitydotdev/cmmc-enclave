output "shipper_role_arn" {
  description = "IAM role for Fluent Bit or application code shipping logs to the archive bucket."
  value       = aws_iam_role.shipper.arn
}

output "shipper_role_name" {
  description = "IAM role name (referenced by the log archive bucket policy)."
  value       = aws_iam_role.shipper.name
}

output "s3_log_prefix" {
  description = "S3 key prefix inside the log archive bucket for workload application logs."
  value       = "workload-application-logs"
}