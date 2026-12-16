data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Instance EC2 isolée utilisée uniquement en Phase 2 (remplacée par l'ALB + ASG en Phase 3)
resource "aws_instance" "app" {
  count = var.enable_phase2 && !var.enable_phase3 ? 1 : 0

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.app[0].id]
  iam_instance_profile   = local.app_instance_profile_name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional"
  }

  user_data = templatefile("${path.module}/scripts/user_data_phase2.sh.tftpl", {
    app_port = var.app_port
  })

  depends_on = [
    aws_db_instance.mysql,
    aws_secretsmanager_secret_version.db
  ]

  tags = {
    Name = "${var.project_name}-phase2-app"
  }
}

resource "aws_cloud9_environment_ec2" "admin" {
  count = var.enable_phase2 && var.enable_cloud9 ? 1 : 0

  name                        = "${var.project_name}-cloud9"
  instance_type               = var.cloud9_instance_type
  image_id                    = var.cloud9_image_id
  subnet_id                   = aws_subnet.public.id
  automatic_stop_time_minutes = 30

  tags = {
    Name = "${var.project_name}-cloud9"
  }
}
