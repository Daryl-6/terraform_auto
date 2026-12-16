locals {
  create_iam_role = var.enable_phase2 && var.iam_instance_profile_name == null
}

resource "aws_iam_role" "app" {
  count = local.create_iam_role ? 1 : 0

  name = "${var.project_name}-app-role"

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

  tags = {
    Name = "${var.project_name}-app-role"
  }
}

resource "aws_iam_role_policy" "secrets_read" {
  count = local.create_iam_role ? 1 : 0

  name = "${var.project_name}-secrets-read"
  role = aws_iam_role.app[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          aws_secretsmanager_secret.db[0].arn
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "app" {
  count = local.create_iam_role ? 1 : 0

  name = "${var.project_name}-app-profile"
  role = aws_iam_role.app[0].name
}

locals {
  app_instance_profile_name = var.enable_phase2 ? (
    var.iam_instance_profile_name != null
    ? var.iam_instance_profile_name
    : aws_iam_instance_profile.app[0].name
  ) : null
}
