# Interface VPC endpoints in the Fathom stack VPC. The template exposes VpcId,
# VpcCidr and PrivateSubnetIds; S3 uses the template's gateway endpoint when NAT is on.

locals {
  grc_vpc_id   = aws_cloudformation_stack.fathom.outputs["VpcId"]
  grc_vpc_cidr = aws_cloudformation_stack.fathom.outputs["VpcCidr"]
  grc_private_subnet_ids = [
    for s in split(",", aws_cloudformation_stack.fathom.outputs["PrivateSubnetIds"]) : trimspace(s)
    if trimspace(s) != ""
  ]
  svc_prefix            = "com.amazonaws.${data.aws_region.current.region}"
  grc_endpoint_services = var.grc_interface_endpoint_services
  grc_endpoints_enabled = length(local.grc_endpoint_services) > 0
  grc_endpoint_name     = "${var.name_prefix}-fathom"
}

resource "aws_security_group" "grc_interface_endpoints" {
  count = local.grc_endpoints_enabled ? 1 : 0

  name_prefix = "${local.grc_endpoint_name}-vpce-"
  description = "Interface endpoints: HTTPS from the VPC CIDR only"
  vpc_id      = local.grc_vpc_id
  tags        = merge(var.tags, { Name = "${local.grc_endpoint_name}-vpce" })

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [aws_cloudformation_stack.fathom]
}

resource "aws_vpc_security_group_ingress_rule" "grc_interface_endpoints_https" {
  count = local.grc_endpoints_enabled ? 1 : 0

  security_group_id = aws_security_group.grc_interface_endpoints[0].id
  description       = "HTTPS from VPC"
  cidr_ipv4         = local.grc_vpc_cidr
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_endpoint" "grc_interface" {
  for_each = local.grc_endpoints_enabled ? toset(local.grc_endpoint_services) : toset([])

  vpc_id              = local.grc_vpc_id
  service_name        = "${local.svc_prefix}.${each.value}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = local.grc_private_subnet_ids
  security_group_ids  = [aws_security_group.grc_interface_endpoints[0].id]
  private_dns_enabled = true

  tags = merge(var.tags, { Name = "${local.grc_endpoint_name}-${each.value}" })

  depends_on = [aws_cloudformation_stack.fathom]
}