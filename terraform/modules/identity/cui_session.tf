# Deny Session Manager on EC2 instances tagged cui=true (commercial regions have no FIPS SSM path).
# FathomOperator carries the same deny inside data.aws_iam_policy_document.fathom (one inline policy per set).

data "aws_iam_policy_document" "deny_ssm_on_cui_instances" {
  statement {
    sid    = "DenyStartSessionOnCuiInstances"
    effect = "Deny"
    actions = [
      "ssm:StartSession",
    ]
    resources = [
      "arn:${local.partition}:ec2:*:*:instance/*",
      "arn:${local.partition}:ssm:*:*:document/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "ssm:resourceTag/cui"
      values   = ["true"]
    }
  }
}

resource "aws_ssoadmin_permission_set_inline_policy" "deny_cui_session_admin" {
  provider           = aws.management
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.this["Admin"].arn
  inline_policy      = data.aws_iam_policy_document.deny_ssm_on_cui_instances.json

  depends_on = [aws_ssoadmin_managed_policy_attachment.admin]
}