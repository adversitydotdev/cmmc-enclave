locals {
  session_log_group = coalesce(var.session_log_group_name, "/${var.name_prefix}/session-manager")

  # Backstop masking for known CUI identifier shapes (not a FIPS control; see SCOPE section 9, item 15).
  data_protection_policy = {
    Name    = "${var.name_prefix}-workload-cui-backstop"
    Version = "2021-06-01"
    Configuration = {
      CustomDataIdentifier = [
        {
          Name  = "CageCode"
          Regex = "(?i)(?:CAGE[\\s:-]*)?\\b[0-9A-Z]{5}\\b"
        },
        {
          Name  = "DoDContractNumber"
          Regex = "\\b(?:(?:FA|SP|W|HQ|N|H|GS|SPR)[A-Z0-9]{2,}-\\d{2}-[A-Z]-\\d{4,}|\\d{2}[A-Z]\\d{3}-\\d{2}-[A-Z]-\\d{4,})\\b"
        },
        {
          Name  = "CuiBanner"
          Regex = "\\b(CUI|CONTROLLED UNCLASSIFIED INFORMATION)\\b"
        },
        {
          Name  = "CuiPortionMark"
          Regex = "\\(CUI(//[A-Z][A-Z\\-/ ]*)?\\)"
        },
      ]
    }
    Statement = [
      {
        Sid            = "MaskKnownCuiPatterns"
        DataIdentifier = ["CageCode", "DoDContractNumber", "CuiBanner", "CuiPortionMark"]
        Operation = {
          Deidentify = {
            MaskConfig = {}
          }
        }
      },
    ]
  }

  session_document_content = {
    schemaVersion = "1.0"
    description   = "${var.name_prefix} Session Manager preferences (non-CUI hosts; cui=true hosts deny StartSession)."
    sessionType   = "Standard_Stream"
    inputs = {
      s3BucketName                = ""
      s3KeyPrefix                 = ""
      s3EncryptionEnabled         = true
      cloudWatchLogGroupName      = local.session_log_group
      cloudWatchEncryptionEnabled = true
      cloudWatchStreamingEnabled  = false
      kmsKeyId                    = var.kms_key_arn
      idleSessionTimeout          = tostring(var.session_idle_timeout_minutes)
      maxSessionDuration          = ""
      runAsEnabled                = false
      runAsDefaultUser            = ""
    }
  }
}