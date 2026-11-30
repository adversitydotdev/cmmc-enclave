# Fathom runbook (grc account)

Manual steps and operational notes for Fathom in the dedicated grc account. Terraform lives in `terraform/stacks/baseline/` and `terraform/modules/fathom/`.

## DNS egress control (Route 53 Resolver DNS Firewall, #61)

Fathom tasks run in a private subnet with NAT. Security groups allow HTTPS broadly; **destination control is DNS-based**: the enclave attaches a Route 53 Resolver DNS Firewall rule group to the grc VPC.

### What it does and does not do

- **Does:** Log or block DNS lookups for names outside the allow list (default **ALERT**, so resolution still succeeds but unmatched queries are visible in logs).
- **Does not:** Stop a task from connecting to an IP address directly (no SNI / IP allow list). Document that limitation in assessments.

### Allow list sources

| Source | Where it is configured |
|--------|-------------------------|
| AWS APIs in the home region | Computed in `grc_dns_firewall` (`*.amazonaws.com` and regional suffix) |
| Integration `egress` in manifest.yaml | `grc_dns_firewall_integration_egress_domains` in baseline tfvars |
| GitHub library pulls | `grc_dns_firewall_include_github_library` (default true) |
| Workspace / OIDC sign-in | Hostname from `fathom_oidc_issuer` plus any `grc_dns_firewall_extra_allowed_domains` |
| Tenant-specific hosts | `grc_dns_firewall_extra_allowed_domains` |

### Add a new integration's egress hosts

1. Open the integration package `manifest.yaml` and copy every entry under `egress` (for example `*.okta.com`, `api.github.com`).
2. Add those names to `grc_dns_firewall_integration_egress_domains` in `terraform/baseline.auto.tfvars.json` (or merge into the list if you replaced the default).
3. If the integration needs per-tenant hostnames (Google Workspace admin SDK, custom IdP), add them under `grc_dns_firewall_extra_allowed_domains`.
4. Run `terraform plan` on `stacks/baseline`. Expect **only new or in-place DNS Firewall and logging resources**, no replacements on the Fathom stack.
5. Apply during a change window. With default `ALERT`, watch Resolver query logs for a few days before considering `BLOCK`.

### Switch from ALERT to BLOCK

`grc_dns_firewall_action` accepts `ALERT` or `BLOCK`. Default is `ALERT` so existing stacks keep resolving unknown names while you tune the allow list.

Only set `BLOCK` after query logs from a real deployment show no false positives (see cmmc-enclave#39). Wrong timing can cut off integrations.

### Query logs

Resolver query logs land in CloudWatch Logs in grc (encrypted with the grc CMK, retention `grc_dns_firewall_log_retention_days`), then ship to the log archive bucket under `AWSLogs/<grc-account>/CloudWatchLogs/Grc/` (same pattern as #60).

Review ALERT hits with Athena or CloudWatch Logs Insights on the archive copy.

### Terraform variables (baseline stack)

| Variable | Default | Purpose |
|----------|---------|---------|
| `grc_dns_firewall_action` | `ALERT` | Catch-all for names not on the allow list |
| `grc_dns_firewall_integration_egress_domains` | fathom-aws/github/okta egress | From integration manifests |
| `grc_dns_firewall_extra_allowed_domains` | `[]` | Tenant-specific hosts |
| `grc_dns_firewall_include_github_library` | `true` | github.com and raw.githubusercontent.com |
| `grc_dns_firewall_log_retention_days` | `365` | CW retention in grc |