# Workload application log shipper: IAM role for Fluent Bit or in-app S3 writers (#62).
# Objects land in the log archive bucket under workload-application-logs/ (KMS logs CMK).
# Callers must set AWS_USE_FIPS_ENDPOINT=true (or use_fips_endpoint in SDKs) so traffic uses s3-fips PrivateLink.

locals {
  shipper_role_name = "${var.name_prefix}-workload-application-log-shipper"
  log_prefix        = "workload-application-logs"
}

data "aws_iam_policy_document" "assume" {
  provider = aws.workload

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type = "Service"
      identifiers = [
        "ecs-tasks.amazonaws.com",
        "ec2.amazonaws.com",
      ]
    }
  }
}

data "aws_iam_policy_document" "shipper" {
  provider = aws.workload

  statement {
    sid = "PutApplicationLogs"
    actions = [
      "s3:PutObject",
      "s3:AbortMultipartUpload",
      "s3:ListMultipartUploadParts",
    ]
    resources = ["${var.log_archive_bucket_arn}/${local.log_prefix}/*"]
  }

  statement {
    sid = "ListApplicationLogPrefix"
    actions = [
      "s3:ListBucket",
      "s3:ListBucketMultipartUploads",
    ]
    resources = [var.log_archive_bucket_arn]
    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["${local.log_prefix}/*"]
    }
  }

  statement {
    sid = "ArchiveLogsKms"
    actions = [
      "kms:Encrypt",
      "kms:GenerateDataKey*",
      "kms:DescribeKey",
    ]
    resources = [var.log_archive_kms_key_arn]
  }
}

resource "aws_iam_role" "shipper" {
  provider           = aws.workload
  name               = local.shipper_role_name
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = merge(var.tags, { Name = local.shipper_role_name })
}

resource "aws_iam_role_policy" "shipper" {
  provider = aws.workload
  name     = "application-logs-to-archive"
  role     = aws_iam_role.shipper.id
  policy   = data.aws_iam_policy_document.shipper.json
}