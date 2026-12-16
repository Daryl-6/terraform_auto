resource "aws_security_group" "alb" {
  count = var.enable_phase3 ? 1 : 0

  name        = "${var.project_name}-alb-sg"
  description = "Autorise le trafic HTTP entrant vers l'Application Load Balancer (Phase 3)"
  vpc_id      = aws_vpc.poc.id

  ingress {
    description = "HTTP public vers ALB"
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
    Name = "${var.project_name}-alb-sg"
  }
}

resource "aws_security_group" "app" {
  count = var.enable_phase2 ? 1 : 0

  name        = "${var.project_name}-app-sg"
  description = "Autorise HTTP (ALB en Phase 3, public en Phase 2) et SSH vers les serveurs web"
  vpc_id      = aws_vpc.poc.id

  ingress {
    description = "SSH administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  dynamic "ingress" {
    for_each = var.enable_phase3 ? [1] : []
    content {
      description     = "HTTP depuis l'ALB uniquement (Phase 3)"
      from_port       = var.app_port
      to_port         = var.app_port
      protocol        = "tcp"
      security_groups = [aws_security_group.alb[0].id]
    }
  }

  dynamic "ingress" {
    for_each = var.enable_phase3 ? [] : [1]
    content {
      description = "HTTP public direct (Phase 2 sans ALB)"
      from_port   = var.app_port
      to_port     = var.app_port
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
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
  description = "Autorise MySQL (3306) uniquement depuis les serveurs web et le sous-reseau public (Cloud9)"
  vpc_id      = aws_vpc.poc.id

  ingress {
    description     = "MySQL depuis les serveurs d'application"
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
