#!/usr/bin/env bash
# Standalone OpenClaw bootstrap script (for reference or manual runs on EC2).
# When using Terraform, this logic is embedded in EC2 user data; you do not need to run this.
# Usage: AWS_REGION=us-east-1 [USE_BEDROCK=1] [SECRET_ARN=...] ./bootstrap-openclaw.sh

set -e
export PATH="/usr/local/bin:$PATH"

AWS_REGION="${AWS_REGION:-us-east-1}"
export AWS_REGION
export AWS_DEFAULT_REGION="$AWS_REGION"

echo "Installing OpenClaw..."
curl -fsSL https://openclaw.ai/install.sh | bash

CONFIG_DIR="${HOME}/.openclaw"
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"

if [ "${USE_BEDROCK:-0}" = "1" ]; then
  echo "Configuring Bedrock (IAM auth)..."
  BEDROCK_MODEL="${BEDROCK_MODEL_ID:-anthropic.claude-3-5-sonnet-20241022-v2:0}"
  cat > "$CONFIG_DIR/openclaw.json" << EOF
{
  "models": {
    "bedrockDiscovery": {
      "enabled": true,
      "region": "$AWS_REGION",
      "providerFilter": ["anthropic", "amazon"],
      "refreshInterval": 3600,
      "defaultContextWindow": 32000,
      "defaultMaxTokens": 4096
    }
  },
  "agents": {
    "defaults": {
      "model": { "primary": "$BEDROCK_MODEL" }
    }
  }
}
EOF
  chmod 600 "$CONFIG_DIR/openclaw.json"
fi

if [ -n "$SECRET_ARN" ]; then
  echo "Fetching secrets from Secrets Manager..."
  dnf install -y jq 2>/dev/null || yum install -y jq 2>/dev/null || true
  SECRET_JSON=$(aws secretsmanager get-secret-value --secret-id "$SECRET_ARN" --query SecretString --output text 2>/dev/null || true)
  if [ -n "$SECRET_JSON" ]; then
    mkdir -p /etc/openclaw
    echo "$SECRET_JSON" > /etc/openclaw/secrets.json
    chmod 600 /etc/openclaw/secrets.json
  fi
fi

echo "Bootstrap complete. Start OpenClaw with: openclaw tui  or  systemctl --user start openclaw-gateway"
