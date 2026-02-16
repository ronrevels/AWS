# ------------------------------------------------------------------------------
# Security group: no inbound from internet; egress for HTTPS (and HTTP for updates if no VPC endpoints)
# ------------------------------------------------------------------------------
resource "aws_security_group" "openclaw" {
  name_prefix = "${var.environment}-openclaw-"
  vpc_id      = var.vpc_id
  description = "OpenClaw EC2 - no inbound; egress for SSM/Bedrock/updates"

  # No inbound rules - SSM uses outbound-only connections from the instance

  egress {
    description = "HTTPS for SSM, Bedrock, Secrets Manager, and package updates"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "HTTP for package updates when not using VPC endpoints"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "NTP"
    from_port   = 123
    to_port     = 123
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ------------------------------------------------------------------------------
# IAM role and instance profile
# ------------------------------------------------------------------------------
resource "aws_iam_role" "openclaw" {
  name = "${var.environment}-openclaw-instance"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

# SSM Session Manager (required for SSM agent and port forwarding)
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.openclaw.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Bedrock invoke (when use_bedrock is true)
resource "aws_iam_role_policy" "bedrock" {
  count = var.use_bedrock ? 1 : 0

  name = "${var.environment}-openclaw-bedrock"
  role = aws_iam_role.openclaw.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
          "bedrock:ListFoundationModels"
        ]
        Resource = "*"
      }
    ]
  })
}

# Secrets Manager read (when use_external_llm is true) - single secret only
resource "aws_iam_role_policy" "secrets" {
  count = var.use_external_llm && var.secrets_manager_secret_arn != null ? 1 : 0

  name = "${var.environment}-openclaw-secrets"
  role = aws_iam_role.openclaw.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = var.secrets_manager_secret_arn
      }
    ]
  })
}

resource "aws_iam_instance_profile" "openclaw" {
  name = "${var.environment}-openclaw-instance"
  role = aws_iam_role.openclaw.name
}

# ------------------------------------------------------------------------------
# EC2 instance with IMDSv2, encrypted EBS, user data
# ------------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-kernel-*-arm64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# x86 AMI (e.g. t3.small)
data "aws_ami" "amazon_linux_2023_x86" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-kernel-*-x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

locals {
  is_graviton = can(regex("t4g|c7g", var.instance_type))
  ami_id      = local.is_graviton ? data.aws_ami.amazon_linux_2023.id : data.aws_ami.amazon_linux_2023_x86.id
}

resource "aws_instance" "openclaw" {
  ami                    = local.ami_id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.openclaw.id]
  iam_instance_profile   = aws_iam_instance_profile.openclaw.name

  root_block_device {
    volume_size           = var.root_volume_size_gb
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"   # IMDSv2 only
    http_put_response_hop_limit = 1
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh.tpl", {
    aws_region       = var.aws_region
    use_bedrock      = var.use_bedrock
    use_external_llm = var.use_external_llm
    bedrock_model_id = var.bedrock_model_id
    secret_arn       = var.secrets_manager_secret_arn
  }))

  user_data_replace_on_change = true
}
