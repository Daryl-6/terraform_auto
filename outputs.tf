output "vpc_id" {
  description = "ID du VPC partagé"
  value       = aws_vpc.poc.id
}

output "public_subnet_ids" {
  description = "IDs des sous-réseaux publics (1 en Phase 1/2, 2 en Phase 3)"
  value       = local.public_subnet_ids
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

# --- Sorties Phase 2 & Phase 3 ---

output "private_subnet_ids" {
  description = "IDs des sous-réseaux privés (Amazon RDS)"
  value       = aws_subnet.private[*].id
}

output "app_instance_id" {
  description = "ID de l'instance EC2 isolée (Phase 2 uniquement ; null en Phase 3)"
  value       = try(aws_instance.app[0].id, null)
}

output "app_public_ip" {
  description = "IP publique de l'instance EC2 isolée (Phase 2 uniquement ; null en Phase 3)"
  value       = try(aws_instance.app[0].public_ip, null)
}

output "alb_dns_name" {
  description = "Nom DNS de l'Application Load Balancer (Phase 3)"
  value       = try(aws_lb.app[0].dns_name, null)
}

output "asg_name" {
  description = "Nom du groupe Auto Scaling (Phase 3)"
  value       = try(aws_autoscaling_group.app[0].name, null)
}

output "app_url" {
  description = "URL principale d'accès à l'application (ALB en Phase 3, sinon EC2 Phase 2)"
  value = (
    var.enable_phase3
    ? "http://${aws_lb.app[0].dns_name}"
    : (var.enable_phase2 ? "http://${aws_instance.app[0].public_ip}:${var.app_port}" : null)
  )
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

output "ecr_repository_url" {
  description = "URL du dépôt Amazon ECR pour l'image Docker (Phase 4)"
  value       = try(aws_ecr_repository.app[0].repository_url, null)
}
