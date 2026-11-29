output "application_log_group_names" {
  description = "Workload application log groups with data protection masking."
  value       = var.application_log_group_names
}

output "session_manager_document_name" {
  description = "SSM Session document name for Session Manager preferences."
  value       = aws_ssm_document.session_preferences.name
}

output "session_manager_log_group_name" {
  description = "CloudWatch log group for Session Manager session output."
  value       = aws_cloudwatch_log_group.session_manager.name
}