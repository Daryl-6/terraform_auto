output "vpc_id" {
  description = "ID du VPC partagé Phase 1 / Phase 2"
  value       = aws_vpc.poc.id
}

output "public_subnet_id" {
  description = "ID du sous-réseau public"
  value       = aws_subnet.public.id
}

# --- Sorties Phase 1 (pour effectuer la migration Script-3) ---

output "phase1_instance_id" {
  description = "ID de l'instance EC2 Phase 1 (null si désactivée)"
  value       = try(aws_instance.ubuntu_poc[0].id, null)
}

output "phase1_public_ip" {
  description = "IP publique de l'instance EC2 Phase 1 (null si désactivée)"
  value       = try(aws_instance.ubuntu_poc[0].public_ip, null)
}

output "phase1_private_ip" {
  description = "IP privée de l'EC2 Phase 1 à utiliser dans mysqldump (Script-3)"
  value       = try(aws_instance.ubuntu_poc[0].private_ip, null)
}

output "phase1_app_url" {
  description = "URL de l'application Phase 1 (null si désactivée)"
  value       = var.enable_phase1_poc ? "http://${aws_instance.ubuntu_poc[0].public_ip}:${var.app_port}" : null
}

# --- Sorties Phase 2 ---

output "private_subnet_ids" {
  description = "IDs des sous-réseaux privés (Amazon RDS)"
  value       = aws_subnet.private[*].id
}

output "app_instance_id" {
  description = "ID de l'instance EC2 Ubuntu du serveur d'application Phase 2"
  value       = try(aws_instance.app[0].id, null)
}

output "app_public_ip" {
  description = "Adresse IP publique du serveur d'application Phase 2"
  value       = try(aws_instance.app[0].public_ip, null)
}

output "app_url" {
  description = "URL d'accès à l'application web Phase 2"
  value       = var.enable_phase2 ? "http://${aws_instance.app[0].public_ip}:${var.app_port}" : null
}

output "rds_endpoint" {
  description = "Endpoint complet (hôte:port) de l'instance Amazon RDS MySQL"
  value       = try(aws_db_instance.mysql[0].endpoint, null)
}

output "rds_address" {
  description = "Nom d'hôte (sans port) de l'instance Amazon RDS MySQL"
  value       = try(aws_db_instance.mysql[0].address, null)
}

output "secret_name" {
  description = "Nom du secret AWS Secrets Manager"
  value       = try(aws_secretsmanager_secret.db[0].name, null)
}

output "secret_arn" {
  description = "ARN du secret AWS Secrets Manager"
  value       = try(aws_secretsmanager_secret.db[0].arn, null)
}

output "cloud9_environment_id" {
  description = "ID de l'environnement AWS Cloud9 (null si désactivé)"
  value       = try(aws_cloud9_environment_ec2.admin[0].id, null)
}
