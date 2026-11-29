# Workload CUI path controls for 3.13.11: log data protection (backstop) and Session Manager guardrails.

resource "aws_cloudwatch_log_group" "application" {
  provider          = aws.workload
  for_each          = toset(var.application_log_group_names)
  name              = each.value
  retention_in_days = 365
  kms_key_id        = var.kms_key_arn
  tags              = merge(var.tags, { Name = each.value, Tier = "workload-application" })
}

resource "aws_cloudwatch_log_data_protection_policy" "application" {
  provider        = aws.workload
  for_each        = toset(var.application_log_group_names)
  log_group_name  = aws_cloudwatch_log_group.application[each.value].name
  policy_document = jsonencode(local.data_protection_policy)
  depends_on      = [aws_cloudwatch_log_group.application]
}

resource "aws_cloudwatch_log_group" "session_manager" {
  provider          = aws.workload
  name              = local.session_log_group
  retention_in_days = 365
  kms_key_id        = var.kms_key_arn
  tags              = merge(var.tags, { Name = local.session_log_group, Tier = "session-manager" })
}

resource "aws_cloudwatch_log_data_protection_policy" "session_manager" {
  provider        = aws.workload
  log_group_name  = aws_cloudwatch_log_group.session_manager.name
  policy_document = jsonencode(local.data_protection_policy)
}

# Session-type SSM document holding regional Session Manager preferences for the workload account.
resource "aws_ssm_document" "session_preferences" {
  provider        = aws.workload
  name            = "${var.name_prefix}-SessionManagerPreferences"
  document_type   = "Session"
  document_format = "JSON"
  content         = jsonencode(local.session_document_content)
  tags            = var.tags
}

resource "aws_ssm_service_setting" "session_manager_config" {
  provider   = aws.workload
  setting_id = "/ssm/session-manager/session-manager-config"
  setting_value = jsonencode({
    idleSessionTimeout          = tostring(var.session_idle_timeout_minutes)
    cloudWatchLogGroupName      = aws_cloudwatch_log_group.session_manager.name
    cloudWatchEncryptionEnabled = true
    cloudWatchStreamingEnabled  = false
    s3EncryptionEnabled         = true
    kmsKeyId                    = var.kms_key_arn
  })
  depends_on = [aws_cloudwatch_log_group.session_manager, aws_ssm_document.session_preferences]
}