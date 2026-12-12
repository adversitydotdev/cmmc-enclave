# Route 53 Resolver DNS Firewall on the grc VPC (#61).
# DNS name control only: traffic to a raw IP address is out of scope.

locals {
  dns_suffix = data.aws_partition.current.dns_suffix

  aws_service_domains = [
    "*.${local.dns_suffix}",
    "${data.aws_region.current.name}.${local.dns_suffix}",
  ]

  github_domains = var.include_github_library ? [
    "github.com",
    "raw.githubusercontent.com",
    "objects.githubusercontent.com",
  ] : []

  allow_domains = distinct(compact(concat(
    local.aws_service_domains,
    var.integration_egress_domains,
    var.extra_allowed_domains,
    local.github_domains,
    var.oidc_domains,
  )))

  rule_group_name = "${var.name_prefix}-grc-dns-firewall"
  query_log_name  = "${var.name_prefix}-grc-resolver-query"
}

resource "aws_route53_resolver_firewall_domain_list" "allow" {
  name    = "${var.name_prefix}-grc-dns-allow"
  domains = local.allow_domains
  tags    = merge(var.tags, { Name = "${var.name_prefix}-grc-dns-allow" })
}

resource "aws_route53_resolver_firewall_domain_list" "catch_all" {
  name    = "${var.name_prefix}-grc-dns-catch-all"
  domains = ["*"]
  tags    = merge(var.tags, { Name = "${var.name_prefix}-grc-dns-catch-all" })
}

resource "aws_route53_resolver_firewall_rule_group" "grc" {
  name = local.rule_group_name
  tags = merge(var.tags, { Name = local.rule_group_name })
}

resource "aws_route53_resolver_firewall_rule" "allow" {
  name                    = "allow-listed"
  action                  = "ALLOW"
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.grc.id
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.allow.id
  priority                = 100
}

resource "aws_route53_resolver_firewall_rule" "default" {
  name                    = "catch-all"
  action                  = var.action
  firewall_rule_group_id  = aws_route53_resolver_firewall_rule_group.grc.id
  firewall_domain_list_id = aws_route53_resolver_firewall_domain_list.catch_all.id
  priority                = 5000
}

resource "aws_route53_resolver_firewall_rule_group_association" "grc" {
  name                   = "${var.name_prefix}-grc-vpc"
  firewall_rule_group_id = aws_route53_resolver_firewall_rule_group.grc.id
  vpc_id                 = var.vpc_id
  priority               = 101
}

resource "aws_cloudwatch_log_group" "resolver_query" {
  #checkov:skip=CKV_AWS_158:grc CMK is required for Fathom data plane; key policy delegates to the grc account root
  name              = "/aws/route53resolver/${local.query_log_name}"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.kms_key_arn
  tags              = merge(var.tags, { Name = local.query_log_name })
}

resource "aws_route53_resolver_query_log_config" "grc" {
  name            = local.query_log_name
  destination_arn = aws_cloudwatch_log_group.resolver_query.arn
  tags            = merge(var.tags, { Name = local.query_log_name })
}

resource "aws_route53_resolver_query_log_config_association" "grc" {
  resolver_query_log_config_id = aws_route53_resolver_query_log_config.grc.id
  resource_id                  = var.vpc_id
}

resource "aws_cloudwatch_log_subscription_filter" "resolver_query" {
  count = var.log_destination_arn != "" ? 1 : 0

  name            = "${var.name_prefix}-grc-resolver-query"
  log_group_name  = aws_cloudwatch_log_group.resolver_query.name
  filter_pattern  = ""
  destination_arn = var.log_destination_arn
  distribution    = "ByLogStream"

  depends_on = [
    aws_route53_resolver_query_log_config.grc,
    aws_cloudwatch_log_group.resolver_query,
  ]
}