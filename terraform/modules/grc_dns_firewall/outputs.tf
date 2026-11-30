output "firewall_rule_group_id" {
  description = "Route 53 Resolver DNS Firewall rule group id."
  value       = aws_route53_resolver_firewall_rule_group.grc.id
}

output "allow_domain_count" {
  description = "Number of domains on the allow list (after de-duplication)."
  value       = length(local.allow_domains)
}

output "action" {
  description = "Effective catch-all action (ALERT or BLOCK)."
  value       = var.action
}

output "query_log_config_id" {
  description = "Resolver query log configuration id for the grc VPC."
  value       = aws_route53_resolver_query_log_config.grc.id
}

output "query_log_group_name" {
  description = "CloudWatch log group receiving Resolver query logs in grc."
  value       = aws_cloudwatch_log_group.resolver_query.name
}