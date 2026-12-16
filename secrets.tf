resource "aws_secretsmanager_secret" "db" {
  count = var.enable_phase2 ? 1 : 0

  name                    = var.secret_name
  description             = "Database secret for web app (Phase 2)"
  recovery_window_in_days = 0

  tags = {
    Name = var.secret_name
  }
}

resource "aws_secretsmanager_secret_version" "db" {
  count = var.enable_phase2 ? 1 : 0

  secret_id = aws_secretsmanager_secret.db[0].id

  secret_string = jsonencode({
    user     = var.db_username
    password = var.db_password
    host     = aws_db_instance.mysql[0].address
    db       = var.db_name
  })
}
