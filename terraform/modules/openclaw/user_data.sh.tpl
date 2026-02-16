#!/bin/bash
set -e
export PATH="/usr/local/bin:$PATH"

# Ensure AWS region for SDK (IMDSv2 and instance role are used automatically)
export AWS_REGION="${aws_region}"
export AWS_DEFAULT_REGION="${aws_region}"

# Install OpenClaw (use latest; ensure CVE-2026-25253 patched version in production)
curl -fsSL https://openclaw.ai/install.sh | bash

# Config directory (install may create 'openclaw' user; we write to root first then apply to openclaw if present)
CONFIG_DIR="/root/.openclaw"
mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"

if ${use_bedrock}; then
  # Bedrock: IAM auth, no API keys. Use bedrockDiscovery for auto model discovery.
  cat > "$CONFIG_DIR/openclaw.json" << 'OPENCLAW_BEDROCK'
{
  "models": {
    "bedrockDiscovery": {
      "enabled": true,
      "region": "AWS_REGION_PLACEHOLDER",
      "providerFilter": ["anthropic", "amazon"],
      "refreshInterval": 3600,
      "defaultContextWindow": 32000,
      "defaultMaxTokens": 4096
    }
  },
  "agents": {
    "defaults": {
      "model": { "primary": "BEDROCK_MODEL_PLACEHOLDER" }
    }
  }
}
OPENCLAW_BEDROCK
  sed -i "s|AWS_REGION_PLACEHOLDER|${aws_region}|g" "$CONFIG_DIR/openclaw.json"
  sed -i "s|BEDROCK_MODEL_PLACEHOLDER|${bedrock_model_id}|g" "$CONFIG_DIR/openclaw.json"
  chmod 600 "$CONFIG_DIR/openclaw.json"
fi

if ${use_external_llm}; then
  # External LLM: fetch secret and merge into config (secret contains API keys / channel tokens)
  SECRET_ARN="${secret_arn}"
  if [ -n "$SECRET_ARN" ]; then
    dnf install -y jq 2>/dev/null || yum install -y jq 2>/dev/null || true
    SECRET_JSON=$(aws secretsmanager get-secret-value --secret-id "$SECRET_ARN" --query SecretString --output text 2>/dev/null || true)
    if [ -n "$SECRET_JSON" ]; then
      mkdir -p /etc/openclaw
      echo "$SECRET_JSON" > /etc/openclaw/secrets.json
      chmod 600 /etc/openclaw/secrets.json
      if command -v jq >/dev/null 2>&1; then
        for key in OPENAI_API_KEY ANTHROPIC_API_KEY TELEGRAM_BOT_TOKEN; do
          val=$(echo "$SECRET_JSON" | jq -r --arg k "$key" '.[$k] // empty')
          [ -n "$val" ] && echo "export $key='$val'" >> /etc/openclaw/env.sh
        done
      fi
      [ -f /etc/openclaw/env.sh ] && chmod 600 /etc/openclaw/env.sh
    fi
  fi
fi

# If install created an openclaw user, copy config there and run gateway as that user
if getent passwd openclaw >/dev/null 2>&1; then
  OPENCLAW_HOME=$(getent passwd openclaw | cut -d: -f6)
  mkdir -p "$OPENCLAW_HOME/.openclaw"
  cp -a "$CONFIG_DIR"/* "$OPENCLAW_HOME/.openclaw/" 2>/dev/null || true
  chown -R openclaw:openclaw "$OPENCLAW_HOME/.openclaw"
  [ -f /etc/openclaw/secrets.json ] && cp /etc/openclaw/secrets.json "$OPENCLAW_HOME/.openclaw/" && chown openclaw:openclaw "$OPENCLAW_HOME/.openclaw/secrets.json"
fi

# Start or enable OpenClaw gateway (name may be openclaw-gateway or clawdbot-gateway depending on version)
if command -v openclaw >/dev/null 2>&1; then
  if [ -d /etc/systemd/system ]; then
    (systemctl enable openclaw-gateway 2>/dev/null || systemctl enable clawdbot-gateway 2>/dev/null || true)
    (systemctl start openclaw-gateway 2>/dev/null || systemctl start clawdbot-gateway 2>/dev/null || true)
  fi
  # User-level service if installed under a user
  if getent passwd openclaw >/dev/null 2>&1; then
    su - openclaw -c "systemctl --user enable openclaw-gateway 2>/dev/null || true; systemctl --user start openclaw-gateway 2>/dev/null || true" || true
  fi
fi

# Signal success for cloud-init
echo "OpenClaw bootstrap completed" > /var/log/openclaw-bootstrap.log
