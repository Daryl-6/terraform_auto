# --- Ressources Phase 1 conservées pour la migration (désactivables via enable_phase1_poc = false) ---

resource "aws_security_group" "poc_sg" {
  count = var.enable_phase1_poc ? 1 : 0

  name        = "${var.project_name}-phase1-sg"
  description = "Allow SSH (22), HTTP app port, and MySQL from public subnet (Cloud9 migration)"
  vpc_id      = aws_vpc.poc.id

  ingress {
    description = "SSH administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  ingress {
    description = "Application web Phase 1"
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "MySQL depuis le sous-reseau public (migration Script-3 depuis Cloud9)"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    cidr_blocks = [var.public_subnet_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-phase1-sg"
  }
}

resource "aws_instance" "ubuntu_poc" {
  count = var.enable_phase1_poc ? 1 : 0

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.poc_sg[0].id]

  user_data = templatefile("${path.module}/scripts/user_data_phase1.sh.tftpl", {
    app_port = var.app_port
  })

  lifecycle {
    ignore_changes = [ami, user_data]
  }

  tags = {
    Name = "${var.project_name}-phase1-ubuntu"
  }
}
