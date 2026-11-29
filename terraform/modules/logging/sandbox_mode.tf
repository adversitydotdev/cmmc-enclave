check "sandbox_mode_guard" {
  assert {
    condition     = !var.sandbox_mode || can(regex("(?i)sandbox", var.name_prefix))
    error_message = "sandbox_mode is true but name_prefix does not contain sandbox. Member AWS account names are derived from name_prefix; use a sandbox-only prefix."
  }
}

resource "terraform_data" "sandbox_mode_plan_notice" {
  count = var.sandbox_mode ? 1 : 0

  input = "SANDBOX MODE: log archive Object Lock is GOVERNANCE with 1-day retention and force_destroy is enabled on the archive bucket. Objects can be deleted after retention. Do not use in production."
}

output "sandbox_mode_active" {
  description = "Non-null when sandbox_mode relaxed log archive Object Lock for teardown."
  value       = var.sandbox_mode ? terraform_data.sandbox_mode_plan_notice[0].input : null
}