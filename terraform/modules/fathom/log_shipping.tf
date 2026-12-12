# Central log archive shipping for Fathom-owned log groups (#60).

locals {
  api_log_group_name = try(aws_cloudformation_stack.fathom.outputs["ApiLogGroupName"], "")
  web_log_group_name = try(aws_cloudformation_stack.fathom.outputs["WebLogGroupName"], "")
  job_log_group_name = try(aws_cloudformation_stack.fathom.outputs["JobLogGroupName"], "")

  database_endpoint = try(aws_cloudformation_stack.fathom.outputs["DatabaseEndpoint"], "")
  db_identifier     = local.database_endpoint != "" ? element(split(".", local.database_endpoint), 0) : ""

  rds_postgresql_log_group = var.rds_log_exports && local.db_identifier != "" ? "/aws/rds/instance/${local.db_identifier}/postgresql" : ""

  fathom_ship_log_groups = toset(compact([
    local.api_log_group_name,
    local.web_log_group_name,
    local.job_log_group_name,
    local.rds_postgresql_log_group,
  ]))
}

resource "aws_cloudwatch_log_group" "rds_postgresql" {
  #checkov:skip=CKV_AWS_158:RDS export log group KMS ships with shared KmsKeyArn in adversitydotdev/fathom#10
  count = local.rds_postgresql_log_group != "" ? 1 : 0

  name              = local.rds_postgresql_log_group
  retention_in_days = var.log_retention_days

  lifecycle {
    ignore_changes = [tags, tags_all]
  }

  depends_on = [aws_cloudformation_stack.fathom]
}

resource "aws_cloudwatch_log_subscription_filter" "fathom" {
  for_each = var.log_destination_arn != "" ? local.fathom_ship_log_groups : toset([])

  name            = "${var.name_prefix}-fathom-${replace(trimprefix(each.value, "/"), "/", "-")}"
  log_group_name  = each.value
  filter_pattern  = ""
  destination_arn = var.log_destination_arn
  distribution    = "ByLogStream"

  depends_on = [
    aws_cloudformation_stack.fathom,
    aws_cloudwatch_log_group.rds_postgresql,
  ]
}