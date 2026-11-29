# Sandbox end-to-end deploy and timing

Manual runbook for the first **standard tier** sandbox deploy (issue [#39](https://github.com/adversitydotdev/cmmc-enclave/issues/39)). ITAR waits on the D8 decision. David runs this by hand with `scripts/bootstrap`; do not use production credentials or tenants.

Timing follows [SCOPE.md](../SCOPE.md) section 1 (D3): **wizard fill time plus Terraform/bootstrap stages are on the clock** toward the under-one-hour objective. **Vendor waits** (new AWS member accounts, DNS, Workspace Assured Controls provisioning, manual runbook sections) are **off the clock** and recorded separately.

## Prerequisites

### AWS

- A dedicated **sandbox management account** with Organizations enabled (or permission to create an org in that account). Every member account name uses `name_prefix`; for sandbox runs **`name_prefix` must contain the substring `sandbox`** (for example `acme-sandbox`).
- IAM admin in the management account (or a role that can create member accounts and run Terraform via `OrganizationAccountAccessRole`).
- Billing alerts or a spend cap you are willing to hit for one run ([SCOPE.md](../SCOPE.md) section 13 lists services that bill on first apply).
- Terraform, tflint, and other tools at the versions in [mise.toml](../../mise.toml) (`mise exec` as CI does).
- Optional: S3 remote state and a profile, passed to bootstrap with `--backend-config` and `--profile`.

### Google Workspace

- Throwaway tenant per issue [#57](https://github.com/adversitydotdev/cmmc-enclave/issues/57): Enterprise Plus with Assured Controls Plus (test tenant), **not** production. All writes go to this tenant only.
- Service accounts and domain-wide delegation per [workspace.md](workspace.md) sections 1 to 2 before the bootstrap `workspace` stage.
- `GOOGLEWORKSPACE_CREDENTIALS` pointing at the Terraform service account key JSON (or `credentials` in workspace tfvars).

### Wizard output

- Complete the enclave wizard and export **enclave-config-v1** (directory or zip) with:
  - `tier = standard`
  - `name_prefix` containing `sandbox`
  - `tags.environment` (and other required tags) appropriate for sandbox
  - `sandbox_mode = true` in `terraform/baseline.auto.tfvars.json` (see Teardown below)
- Record **wizard fill duration** in seconds when you finish the wizard (bootstrap does not measure it). Pass it as `scripts/bootstrap --wizard-seconds SEC` or `scripts/time-stages --wizard-seconds SEC` when exporting CSV.

### Repository tests before deploy

From the repo root (same checks as [.github/workflows/](../../.github/workflows/)):

```bash
terraform fmt -check -recursive -diff   # in terraform/
# terraform init -backend=false && terraform validate  # each stack under terraform/stacks/
mise exec -- bash -lc 'for d in terraform/stacks/*/; do terraform -chdir="$d" init -backend=false -input=false && terraform -chdir="$d" validate; done'
python3 -m unittest discover -s tests/bootstrap
scripts/build-wizard --check
node --test   # in wizard/
```

**All automated tests green** for this runbook means:

1. The repo test entry point above (CI-equivalent `mise`/workflow commands), **and**
2. After deploy, **Fathom automated tests** against the live stack (bootstrap `verify` stage plus Fathom UI or API test runs on the seeded bundle).

Tests without runners (Workspace Policy API reads until [#33](https://github.com/adversitydotdev/cmmc-enclave/issues/33)) are known gaps, not sandbox failures.

## Stage-by-stage procedure

Run from the repo root:

```bash
scripts/bootstrap --config <path-to-enclave-config> --yes \
  --wizard-seconds <WIZARD_SEC> \
  --timing <path-to-enclave-config>/bootstrap-timing.csv
```

Use `--resume` after fixing a failed stage. Use `--plan-only` only for dry plans (no timing verdict for a full deploy).

| Stage | On D3 clock? | What you do | Duration (fill after run) |
|-------|----------------|-------------|---------------------------|
| Wizard | Yes | Fill wizard, export config, set `sandbox_mode` and sandbox `name_prefix` | |
| preflight | Yes | Bootstrap checks tools, config, AWS, Workspace creds | |
| org | Yes | Terraform `stacks/org` (accounts, SCPs, OUs) | |
| baseline-1 | Yes | Terraform `stacks/baseline` with Fathom services off | |
| manual-workspace | **Vendor wait** | Manual steps in [workspace.md](workspace.md); SAML, DNS, Fathom OAuth, Assured Controls | |
| workspace | Yes | Terraform `stacks/workspace` plus `scripts/workspace-policy` | |
| seed-package | Yes | `scripts/package-fathom-seed` | |
| baseline-2 | Yes | Terraform `stacks/baseline` with Fathom and seed enabled | |
| verify | Yes | Terraform outputs, optional `ogrl lint`, Fathom follow-ups | |
| Fathom tests | Post-verify | Run Fathom automated tests on the deployed enclave | |

After bootstrap, refresh the CSV anytime:

```bash
scripts/time-stages --config <path-to-enclave-config> \
  --wizard-seconds <WIZARD_SEC> \
  -o <path-to-enclave-config>/bootstrap-timing.csv
```

Commit a dated copy of the filled timing table to close the timing acceptance criterion on [#39](https://github.com/adversitydotdev/cmmc-enclave/issues/39) (human step after the sandbox run).

### Vendor waits (off clock)

Record these separately in the timing notes column; they are not in `bootstrap-timing.csv` unless you add rows by hand:

- New AWS Organizations member account email confirmation and account creation lag
- DNS propagation for Fathom and SAML
- Google Assured Controls Plus provisioning
- License purchase if not already on the test tenant

## Deploy-time checks

Record pass/fail and evidence for each item. Sources: issues [#22](https://github.com/adversitydotdev/cmmc-enclave/issues/22) to [#26](https://github.com/adversitydotdev/cmmc-enclave/issues/26), [#28](https://github.com/adversitydotdev/cmmc-enclave/issues/28), [#29](https://github.com/adversitydotdev/cmmc-enclave/issues/29), [#50](https://github.com/adversitydotdev/cmmc-enclave/issues/50), [#53](https://github.com/adversitydotdev/cmmc-enclave/issues/53), [#54](https://github.com/adversitydotdev/cmmc-enclave/issues/54), and comments on [#39](https://github.com/adversitydotdev/cmmc-enclave/issues/39).

### Org and SCPs (#22)

- [ ] Policy simulator or test account: all four SCPs behave as intended; `scp_sizes` under 5,120 characters
- [ ] DenyRootUser does not block `sts:AssumeRoot` task sessions
- [ ] Trim service principals that fail in GovCloud if testing GovCloud later: account, iam, tagpolicies, malware-protection.guardduty

### Logging (#23)

- [ ] Apply order: org stack, then baseline (KMS before logging)
- [ ] SNS email subscriptions confirmed
- [ ] Security Hub central configuration and NIST 800-171 standard (standard tier commercial regions)
- [ ] Conformance pack rules supported in the partition you use

### KMS (#24)

- [ ] First apply: org-perimeter Deny still allows cross-account backup copy and restore

### Network (#25)

- [ ] With `enable_reachability_check=true` on grc, Network Insights analysis returns `NetworkPathFound=false`
- [ ] Workload: no IGW attached, no 0.0.0.0/0 route
- [ ] Flow logs delivered to the archive bucket from both relevant accounts
- [ ] `kms-fips` and `sts-fips` PrivateLink resolve from workload; ecr/ssm/logs/secretsmanager endpoints exist in your partition

### Identity (#26)

- [ ] Workspace auto-provisioning (users only) and session settings
- [ ] Suspended Workspace user loses AWS access within 24 hours plus 1 hour

### Providers

- [ ] With `use_fips_endpoint`, pinned standard endpoints for backup, sso-admin and identitystore work; no other service errors

### Workspace tenant (#28)

- [ ] Plan once; read `audit_privilege_candidates`; set `privilege_overrides.audit_viewer` to real privilege names
- [ ] `user_admin` and `help_desk` privilege names resolve (plan precondition)
- [ ] Group-ID role assignment works where documented as user-only
- [ ] Four directory scopes on the DWD client ID: orgunit, user, group, rolemanagement

### Workspace DLP and manual timing (#29)

- [ ] `scripts/workspace-dlp` dry-run then `--apply`; confirm each UNVERIFIED payload key noted in code comments
- [ ] Time each [workspace.md](workspace.md) section; replace estimates (242 minutes total in the table there)
- [ ] Assured Controls Plus console paths and labels from the real tenant

### Gap fixes (#50, #53)

- [ ] Config reads the conformance pack from the SSE-KMS `awsconfigconforms-*` bucket; if not, switch to SSE-S3 (#53)
- [ ] Config delivery-failure events fire (`messageType` suffix `DeliveryFailed`) (#50)
- [ ] Run the three correlation queries on real Federate and ConsoleLogin events; fix email coalesce if needed (#50)

### Workspace Policy API (#54)

- [ ] Probe whether Policy API accepts a write to `service_status` on a test OU
- [ ] If yes, extend `scripts/workspace-policy` for non-FedRAMP-High services on the CUI OU (runbook section 7)
- [ ] Confirm UNVERIFIED request shapes in `workspace-policy`

## sandbox_mode and log retention

Default production behavior: **COMPLIANCE** Object Lock, **365-day** retention on the log archive bucket.

For sandbox teardown only, set in `terraform/baseline.auto.tfvars.json`:

```json
"sandbox_mode": true
```

Requirements:

- `name_prefix` must contain `sandbox` (Terraform **precondition** on apply; plan shows `sandbox_mode_active` and a `terraform_data` notice).
- Log archive bucket uses **GOVERNANCE** mode, **1-day** retention, and `force_destroy` on the archive bucket so objects can age out and the bucket can be removed.

Never set `sandbox_mode` in production.

## Teardown and reset

1. Destroy in reverse dependency order: `terraform destroy` on `stacks/baseline`, then `stacks/workspace`, then `stacks/org` (or close member accounts in the sandbox org).
2. With `sandbox_mode = true`, after retention expires, empty and delete the log archive bucket; other buckets may still need manual emptying if `force_destroy` is false.
3. Remove or suspend the throwaway Workspace test tenant per [#57](https://github.com/adversitydotdev/cmmc-enclave/issues/57).
4. Archive the filled `bootstrap-timing.csv`, deploy-time checklist, and Fathom test results for [#39](https://github.com/adversitydotdev/cmmc-enclave/issues/39).

## SCOPE section 1 working checklist

During or after the sandbox run, mark each item from [SCOPE.md](../SCOPE.md) section 1 with pass/fail and evidence:

- [ ] Users sign in to Workspace and, through Identity Center, to AWS with security keys
- [ ] CUI OU locked down: only FedRAMP High services on, sharing restricted
- [ ] Workspace hardening applied and Policy API checks passing where scripted
- [ ] AWS hardening applied: SCPs, CloudTrail, Config conformance pack, GuardDuty, Security Hub, FIPS, KMS, network boundary
- [ ] AWS and Workspace logs flowing to the log archive
- [ ] Fathom up behind SSO with the enclave bundle and SSP rendered
- [ ] Fathom automated tests for baseline controls passing