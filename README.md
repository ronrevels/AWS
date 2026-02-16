# Security-First AWS Environment for OpenClaw

This repository provides **Terraform** to deploy a security-hardened AWS environment for [OpenClaw](https://openclaw.ai/) (open-source personal AI assistant). Access is **SSM-only** (no SSH), with encrypted storage, IMDSv2, optional Bedrock (IAM-only) or external LLM via Secrets Manager, and audit logging (CloudTrail, VPC Flow Logs).

## Prerequisites

- **AWS CLI v2** – [Install](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- **Terraform** >= 1.0 – [Install](https://developer.hashicorp.com/terraform/downloads)
- **SSM Session Manager plugin** – [Install](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) (for connecting without SSH)
- **AWS account** with permissions to create VPC, EC2, IAM, Secrets Manager, CloudTrail, and VPC Flow Logs

For **Bedrock**: enable Bedrock in the [Bedrock console](https://console.aws.amazon.com/bedrock/) and request model access (e.g. Claude) in your region.

## Quick Start

1. **Clone or copy this repo** and go to the Terraform root:
   ```bash
   cd terraform
   ```

2. **Configure variables** (optional):
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars: region, instance_type, use_bedrock / use_external_llm, etc.
   ```

3. **Initialize and apply**:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

4. **Connect via SSM** (no SSH keys):
   ```bash
   # Copy the command from Terraform output "ssm_connect_command", e.g.:
   aws ssm start-session --target <instance-id> --region us-east-1
   ```

5. **Port-forward the Web UI** (run in a separate terminal, then open `http://localhost:18789/?token=...`):
   ```bash
   # Copy from Terraform output "port_forward_command"
   aws ssm start-session --target <instance-id> --region us-east-1 \
     --document-name AWS-StartPortForwardingSession \
     --parameters '{"portNumber":["18789"],"localPortNumber":["18789"]}'
   ```
   Retrieve the gateway token on the instance (e.g. `cat ~/.openclaw/gateway_token.txt` or under the openclaw user home after SSM connect).

## Architecture

- **VPC** – Dedicated VPC with public subnets (and optional private subnets when `use_private_subnet = true`).
- **EC2** – Single instance (e.g. `t4g.small`) with encrypted EBS, IMDSv2 only, and no inbound security group rules.
- **Access** – SSM Session Manager only; no port 22 open. Use the SSM plugin to connect and to port-forward the OpenClaw Web UI.
- **LLM** – **Bedrock** (default): IAM role only, no API keys. **External**: Secrets Manager holds API keys; instance role has `GetSecretValue` on that secret only.
- **Audit** – Optional CloudTrail (S3) and VPC Flow Logs (CloudWatch Logs with configurable retention).

Optional hardening (see `terraform.tfvars.example`):

- **VPC endpoints** – SSM, EC2 messages, Bedrock so instance traffic stays within AWS.
- **Private subnet + NAT** – EC2 in private subnet; outbound via NAT (for external LLM or package updates).

## Cost (approximate, single region)

| Setup | Monthly |
|------|--------|
| Baseline (public subnet, SSM-only, Bedrock, no VPC endpoints) | ~$17–25 (e.g. t4g.small + 30 GB gp3) |
| Hardened (VPC endpoints, private subnet, NAT, CloudTrail, Flow Logs) | ~$50–65 |

Bedrock usage is additional (per token).

## Operational Security

- **Tool allowlist** – Restrict which shell commands or tools OpenClaw can run; block high-risk commands (e.g. `rm`, arbitrary `curl`) where possible.
- **Direct messages only** – Prefer DMs over group chats to reduce prompt-injection and spoofing risk.
- **Token rotation** – Rotate the OpenClaw gateway token and any Secrets Manager–backed tokens on a schedule.
- **Updates** – Patch OpenClaw and the OS periodically; use a version that includes the CVE-2026-25253 fix.
- **Multi-account** – For stronger isolation, run OpenClaw in a separate AWS account.

## External LLM (Secrets Manager)

When `use_external_llm = true`, Terraform creates a Secrets Manager secret. Set its value manually after deploy:

```bash
aws secretsmanager put-secret-value \
  --secret-id openclaw/openclaw-api-keys \
  --secret-string '{"OPENAI_API_KEY":"sk-...","TELEGRAM_BOT_TOKEN":"..."}'
```

The instance user data expects optional keys such as `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `TELEGRAM_BOT_TOKEN` in the secret JSON. Adjust OpenClaw config or env on the instance as needed for your providers.

## Remote State (optional)

For team use, use an S3 backend with state locking:

1. Create an S3 bucket and DynamoDB table for locks.
2. In `terraform/main.tf`, uncomment and set the `backend "s3"` block.
3. Run `terraform init -reconfigure` and re-apply.

## Destroy

To remove all resources and avoid ongoing cost:

```bash
cd terraform
terraform destroy
```

## References

- [OpenClaw](https://github.com/openclaw/openclaw) – Official repo and docs
- [OpenClaw is Open Source, Not Open Door: A Security-First AWS Guide](https://cloudvisor.co/openclaw-a-security-first-aws-guide/)
- [AWS Samples: OpenClaw on AWS with Bedrock](https://github.com/aws-samples/sample-OpenClaw-on-AWS-with-Bedrock) – CloudFormation alternative; [SECURITY.md](https://github.com/aws-samples/sample-OpenClaw-on-AWS-with-Bedrock/blob/main/SECURITY.md) for checklist and incident response
