# Workload AWS runbook

Manual steps and application patterns for the workload account where Terraform cannot enforce behavior by itself. Source of truth for automation is the `workload_cui_path`, `workload_application_logs`, and `identity` modules.

## Application logs (S3 over s3-fips)

Workload **application** logs that could carry CUI must not use CloudWatch Logs in commercial regions (no FIPS PrivateLink). Ship them to the KMS-encrypted log archive bucket instead. **Infrastructure and metadata** logs (for example container agent diagnostics, VPC flow logs, AWS service logs without application payloads) may stay in CloudWatch.

Terraform provides:

- `s3-fips` interface endpoint on the workload VPC (standard tier).
- IAM role `${name_prefix}-workload-application-log-shipper` in the workload account.
- S3 prefix `workload-application-logs/` on the log archive bucket (SSE-KMS with the logs CMK).
- Glue table `workload_application_logs` and Athena saved query `weekly-workload-application-errors`.

### Object layout

```
s3://<log-archive-bucket>/workload-application-logs/source=<name>/dt=YYYY-MM-DD/<unique>.jsonl.gz
```

Each line is one JSON object. Recommended fields: `timestamp`, `level`, `message`, `logger`, `host`, `trace_id`. Do not log CUI payloads.

When you add a new `source=` value, append it to `projection.source.values` on the Glue table in `terraform/modules/logging/workload_application_logs_table.tf` and apply.

### Fluent Bit (sidecar or daemon)

Prerequisites on the host or task:

1. Attach the shipper role to the task instance profile or ECS task role (or chain `sts:AssumeRole` from the runtime role).
2. Set `AWS_USE_FIPS_ENDPOINT=true` so the AWS SDK targets `s3-fips` and uses the VPC interface endpoint.
3. Set `AWS_REGION` to the enclave home region.

Example output section (adjust `source` tag and bucket name from terraform outputs):

```ini
[OUTPUT]
    Name                  s3
    Match                 application.*
    bucket                <log-archive-bucket-name>
    region                <home-region>
    s3_key_format         /workload-application-logs/source=application/dt=%Y-%m-%d/$UUID.json.gz
    compression           gzip
    content_type          application/x-ndjson
    total_file_size       10M
    upload_timeout        10m
    use_put_object        On
    store_dir             /var/fluent-bit/s3
    auto_retry_requests   true
```

Use the shipper role as the task or instance profile. With recent Fluent Bit AWS S3 output versions, set SSE-KMS on PutObject to the logs CMK (see plugin `sse_kms_key_id` or equivalent). Confirm against the Fluent Bit version you run.

Point the application at Fluent Bit forward/tcp or a log file `[INPUT]` on the same host. Do not configure the `awslogs` driver for application output.

### Application writes directly

Use the AWS SDK with `use_fips_endpoint=True` (or `AWS_USE_FIPS_ENDPOINT=true`) and the shipper role credentials. Call `PutObject` on keys under `workload-application-logs/` with `ServerSideEncryption=aws:kms` and the logs CMK ARN. Prefer gzip JSON lines for large volumes.

### Search

In the log archive account, run saved query `weekly-workload-application-errors` in workgroup `${name_prefix}-audit`, or ad hoc SQL against `${name_prefix}_audit.workload_application_logs`.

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

Session Manager transcripts stay in CloudWatch with data protection masking; they are not application logs.

## Evidence

- Ticket with date, actor, instance ID, option used, and outcome.
- CloudTrail `StartSerialConsoleSession` or instance replacement events.
- Quarterly log review record if transcripts or screenshots were captured.