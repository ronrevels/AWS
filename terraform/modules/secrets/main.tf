# Placeholder secret for external LLM API keys and channel tokens (Telegram, WhatsApp, etc.).
# Set the secret value manually via AWS CLI or Console after apply.
# Expected JSON structure (example): { "openai_api_key": "...", "telegram_bot_token": "...", ... }

resource "aws_secretsmanager_secret" "openclaw" {
  name        = "${var.environment}/openclaw-api-keys"
  description = "OpenClaw external LLM and channel tokens (set value manually)"
}

resource "aws_secretsmanager_secret_version" "openclaw_placeholder" {
  secret_id = aws_secretsmanager_secret.openclaw.id
  # Placeholder; overwrite with real values after deployment
  secret_string = jsonencode({
    _comment = "Replace this with your API keys and channel tokens via AWS Console or CLI: aws secretsmanager put-secret-value --secret-id ${aws_secretsmanager_secret.openclaw.name} --secret-string '{\"openai_api_key\":\"...\",\"telegram_bot_token\":\"...\"}'"
  })
}
