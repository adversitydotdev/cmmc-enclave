# Athena table over workload application logs in the log archive (#62).
# Layout: workload-application-logs/source=<name>/dt=YYYY-MM-DD/<object>.jsonl.gz
# One JSON object per line (Fluent Bit S3 output or direct app writes).

resource "aws_glue_catalog_table" "workload_application_logs" {
  provider      = aws.log_archive
  region        = var.home_region
  database_name = aws_glue_catalog_database.audit.name
  name          = "workload_application_logs"
  table_type    = "EXTERNAL_TABLE"

  parameters = {
    EXTERNAL                      = "TRUE"
    classification                = "json"
    "projection.enabled"          = "true"
    "projection.source.type"      = "enum"
    "projection.source.values"    = "application,fluent-bit"
    "projection.dt.type"          = "date"
    "projection.dt.format"        = "yyyy-MM-dd"
    "projection.dt.range"         = "NOW-3YEARS,NOW"
    "projection.dt.interval"      = "1"
    "projection.dt.interval.unit" = "DAYS"
    "storage.location.template"   = "s3://${aws_s3_bucket.archive.id}/workload-application-logs/source=$${source}/dt=$${dt}"
  }

  partition_keys {
    name = "source"
    type = "string"
  }
  partition_keys {
    name = "dt"
    type = "string"
  }

  storage_descriptor {
    location      = "s3://${aws_s3_bucket.archive.id}/workload-application-logs/"
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.HiveIgnoreKeyTextOutputFormat"

    ser_de_info {
      serialization_library = "org.openx.data.jsonserde.JsonSerDe"
      parameters = {
        "ignore.malformed.json" = "true"
      }
    }

    columns {
      name = "timestamp"
      type = "string"
    }
    columns {
      name = "level"
      type = "string"
    }
    columns {
      name = "message"
      type = "string"
    }
    columns {
      name = "logger"
      type = "string"
    }
    columns {
      name = "host"
      type = "string"
    }
    columns {
      name = "trace_id"
      type = "string"
    }
  }
}

locals {
  workload_app_log_tbl = "${local.glue_db}.workload_application_logs"
  workload_app_week    = "dt >= date_format(date_add('day', -7, current_date), '%Y-%m-%d')"
}

resource "aws_athena_named_query" "workload_application_errors" {
  provider    = aws.log_archive
  region      = var.home_region
  name        = "weekly-workload-application-errors"
  description = "Weekly: ERROR and WARN lines from workload application logs in S3 (3.3.5, 3.13.11)."
  workgroup   = aws_athena_workgroup.audit.id
  database    = aws_glue_catalog_database.audit.name
  query       = <<-EOT
    SELECT timestamp, level, message, host, source
    FROM ${local.workload_app_log_tbl}
    WHERE ${local.workload_app_week}
      AND lower(level) IN ('error', 'warn', 'warning', 'fatal')
    ORDER BY timestamp DESC
  EOT

  depends_on = [aws_glue_catalog_table.workload_application_logs]
}