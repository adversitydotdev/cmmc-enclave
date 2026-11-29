# Workload AWS runbook (Session Manager break-glass)

Manual steps for the workload account where Terraform cannot enforce behavior by itself. Source of truth for automation is the `workload_cui_path` and `identity` modules (#46).

## Session Manager on CUI hosts

Terraform denies `ssm:StartSession` on EC2 instances tagged `cui=true` for the Admin and FathomOperator permission sets. Tag every instance that processes, stores, or transmits CUI with `cui=true` at launch.

**Normal work.** Use Identity Center for CLI and console, deploy changes through the pipeline, and use Session Manager only on non-CUI instances (hosts without `cui=true`).

## Break-glass shell access on a CUI host

Use this only when Session Manager is blocked but you must reach the operating system. Every use is an incident review item.

### Option A: EC2 serial console (preferred)

Prerequisites (one-time in the workload account):

1. Confirm the account supports EC2 serial console in the target Region ([User Guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configure-serial-console.html)).
2. Enable `ec2:EnableSerialConsoleAccess` for the account if it is not already on.
3. Ensure the break-glass or admin principal used for access has `ec2-instance-connect:SendSerialConsoleSSHPublicKey` and related EC2 read permissions on the instance only.

Steps:

1. Open a ticket referencing the instance ID and business reason.
2. Confirm MFA and Identity Center session are active.
3. In the EC2 console, choose the instance, open **Actions** > **Monitor and troubleshoot** > **Connect to serial console** (or use the AWS CLI serial console commands).
4. Perform the minimum change, capture commands in the ticket, and sign out.
5. If CUI may have appeared on the serial console screen, record it as a potential spill and run the quarterly log-content process on any related exports.

### Option B: Rebuilt host

Use when serial console is unavailable or the instance is unhealthy.

1. Create an AMI or launch template from the last known-good configuration without CUI data volumes attached.
2. Launch a replacement instance with the same security groups and subnet, **without** `cui=true` until data is restored from encrypted backups only through a documented restore procedure.
3. Detach encrypted data volumes from the old instance and attach to the replacement following the change ticket.
4. Decommission the old instance after backup verification.

Do not re-enable Session Manager on the CUI instance. Remove `cui=true` only after the instance no longer holds CUI.

## Evidence

- Ticket with date, actor, instance ID, option used, and outcome.
- CloudTrail `StartSerialConsoleSession` or instance replacement events.
- Quarterly log review record if transcripts or screenshots were captured.