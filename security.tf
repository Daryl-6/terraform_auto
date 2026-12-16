resource "aws_security_group" "app" {
  count = var.enable_phase2 ? 1 : 0

  name        = "${var.project_name}-app-sg"
  description = "Autorise HTTP et SSH vers le serveur d'application web (Phase 2)"
  vpc_id      = aws_vpc.poc.id

  ingress {
    description = "SSH administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  ingress {
    description = "Application web HTTP"
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-app-sg"
  }
}

resource "aws_security_group" "rds" {
  count = var.enable_phase2 ? 1 : 0

  name        = "${var.project_name}-rds-sg"
  description = "Autorise MySQL (3306) uniquement depuis le serveur web et le sous-reseau public (Cloud9)"
  vpc_id      = aws_vpc.poc.id

  ingress {
    description     = "MySQL depuis le serveur d'application"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app[0].id]
  }

  ingress {
    description = "MySQL depuis le sous-reseau public (Cloud9 / migration Script-3)"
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
    Name = "${var.project_name}-rds-sg"
  }
}
