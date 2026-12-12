# Cross-account CloudWatch Logs shipping for Fathom (grc -> log archive S3).

locals {
  fathom_destination_name = "${var.name_prefix}-fathom-logs"
  fathom_firehose_name    = "${var.name_prefix}-fathom-logs"
  fathom_s3_prefix        = "AWSLogs/${var.account_ids["grc"]}/CloudWatchLogs/Fathom/"
  fathom_grc_root_arn     = "arn:${local.partition}:iam::${var.account_ids["grc"]}:root"
}

resource "aws_cloudwatch_log_group" "fathom_firehose" {
  provider          = aws.log_archive
  name              = "/aws/kinesisfirehose/${local.fathom_firehose_name}"
  retention_in_days = var.cloudwatch_log_retention_days
  kms_key_id        = var.kms_key_arns.log_archive
  tags              = var.tags
}

data "aws_iam_policy_document" "fathom_firehose_assume" {
  provider = aws.log_archive

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["firehose.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "fathom_firehose" {
  provider           = aws.log_archive
  name               = "${var.name_prefix}-fathom-firehose"
  assume_role_policy = data.aws_iam_policy_document.fathom_firehose_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "fathom_firehose" {
  provider = aws.log_archive

  statement {
    sid = "ArchiveWrite"
    actions = [
      "s3:AbortMultipartUpload",
      "s3:GetBucketLocation",
      "s3:ListBucket",
      "s3:ListBucketMultipartUploads",
      "s3:PutObject",
    ]
    resources = [
      aws_s3_bucket.archive.arn,
      "${aws_s3_bucket.archive.arn}/${local.fathom_s3_prefix}*",
    ]
  }

  statement {
    sid = "ArchiveKey"
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
    ]
    resources = [var.kms_key_arns.log_archive]
    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["s3.${var.home_region}.amazonaws.com"]
    }
  }

  statement {
    sid = "FirehoseStreamKey"
    actions = [
      "kms:Decrypt",
      "kms:GenerateDataKey",
    ]
    resources = [var.kms_key_arns.log_archive]
  }

  statement {
    sid = "DeliveryLogging"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
    ]
    resources = ["${aws_cloudwatch_log_group.fathom_firehose.arn}:*"]
  }
}

resource "aws_iam_role_policy" "fathom_firehose" {
  provider = aws.log_archive
  name     = "fathom-firehose"
  role     = aws_iam_role.fathom_firehose.id
  policy   = data.aws_iam_policy_document.fathom_firehose.json
}

resource "aws_kinesis_firehose_delivery_stream" "fathom" {
  provider    = aws.log_archive
  name        = local.fathom_firehose_name
  destination = "extended_s3"

  server_side_encryption {
    enabled  = true
    key_type = "CUSTOMER_MANAGED_CMK"
    key_arn  = var.kms_key_arns.log_archive
  }

  extended_s3_configuration {
    role_arn            = aws_iam_role.fathom_firehose.arn
    bucket_arn          = aws_s3_bucket.archive.arn
    prefix              = local.fathom_s3_prefix
    error_output_prefix = "${local.fathom_s3_prefix}errors/"
    buffering_size      = 5
    buffering_interval  = 300
    compression_format  = "GZIP"

    cloudwatch_logging_options {
      enabled         = true
      log_group_name  = aws_cloudwatch_log_group.fathom_firehose.name
      log_stream_name = "S3Delivery"
    }
  }

  tags = var.tags

  depends_on = [
    aws_iam_role_policy.fathom_firehose,
    aws_cloudwatch_log_group.fathom_firehose,
  ]
}

data "aws_iam_policy_document" "fathom_cw_to_firehose_assume" {
  provider = aws.log_archive

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["logs.${var.home_region}.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "fathom_cw_to_firehose" {
  provider           = aws.log_archive
  name               = "${var.name_prefix}-fathom-cw-to-firehose"
  assume_role_policy = data.aws_iam_policy_document.fathom_cw_to_firehose_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "fathom_cw_to_firehose" {
  provider = aws.log_archive

  statement {
    actions = [
      "firehose:PutRecord",
      "firehose:PutRecordBatch",
    ]
    resources = [aws_kinesis_firehose_delivery_stream.fathom.arn]
  }
}

resource "aws_iam_role_policy" "fathom_cw_to_firehose" {
  provider = aws.log_archive
  name     = "cw-to-firehose"
  role     = aws_iam_role.fathom_cw_to_firehose.id
  policy   = data.aws_iam_policy_document.fathom_cw_to_firehose.json
}

resource "aws_cloudwatch_log_destination" "fathom" {
  provider   = aws.log_archive
  name       = local.fathom_destination_name
  target_arn = aws_kinesis_firehose_delivery_stream.fathom.arn
  role_arn   = aws_iam_role.fathom_cw_to_firehose.arn
  tags       = var.tags

  depends_on = [aws_iam_role_policy.fathom_cw_to_firehose]
}

data "aws_iam_policy_document" "fathom_destination" {
  provider = aws.log_archive

  statement {
    sid    = "AllowGrcSubscriptionFilters"
    effect = "Allow"
    actions = [
      "logs:PutSubscriptionFilter",
      "logs:DeleteSubscriptionFilter",
      "logs:DescribeSubscriptionFilters",
    ]
    resources = [aws_cloudwatch_log_destination.fathom.arn]
    principals {
      type        = "AWS"
      identifiers = [local.fathom_grc_root_arn]
    }
  }
}

resource "aws_cloudwatch_log_destination_policy" "fathom" {
  provider         = aws.log_archive
  destination_name = aws_cloudwatch_log_destination.fathom.name
  access_policy    = data.aws_iam_policy_document.fathom_destination.json
}