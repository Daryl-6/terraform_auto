variable "aws_region" {
  description = "Région AWS de déploiement (doit rester us-east-1 si le code JS d'origine est utilisé tel quel)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Préfixe de nommage des ressources du projet"
  type        = string
  default     = "admissions-capstone"
}

# --- Contrôle de la migration Phase 1 -> Phase 2 ---

variable "enable_phase1_poc" {
  description = "Déployer/conserver l'instance EC2 Phase 1 (MySQL local) pour la migration. Passer à false après migration vers RDS."
  type        = bool
  default     = true
}

variable "enable_phase2" {
  description = "Déployer les composants Phase 2 (sous-réseaux privés, RDS, Secrets Manager, nouvelle EC2 App, Cloud9)."
  type        = bool
  default     = true
}

# --- Réseau VPC ---

variable "vpc_cidr" {
  description = "Bloc CIDR du VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Bloc CIDR du sous-réseau public (EC2 Phase 1, serveur web Phase 2 et Cloud9)"
  type        = string
  default     = "10.10.1.0/24"
}

variable "private_subnet_cidrs" {
  description = "Blocs CIDR des sous-réseaux privés dans 2 AZ pour le DB Subnet Group RDS"
  type        = list(string)
  default     = ["10.10.10.0/24", "10.10.20.0/24"]

  validation {
    condition     = length(var.private_subnet_cidrs) >= 2
    error_message = "Amazon RDS exige au moins 2 sous-réseaux dans 2 zones de disponibilité différentes."
  }
}

# --- Compute EC2 ---

variable "instance_type" {
  description = "Type d'instance EC2 pour les serveurs web Ubuntu"
  type        = string
  default     = "t3.small"
}

variable "key_name" {
  description = "Nom de la paire de clés SSH EC2"
  type        = string
  default     = "vockey"
}

variable "app_port" {
  description = "Port d'écoute de l'application web"
  type        = number
  default     = 80
}

variable "allowed_ssh_cidr" {
  description = "Plage IP autorisée pour SSH (port 22) vers les instances EC2"
  type        = string
  default     = "0.0.0.0/0"
}

# --- Base de données Amazon RDS MySQL ---

variable "db_name" {
  description = "Nom de la base de données initiale créée dans Amazon RDS"
  type        = string
  default     = "STUDENTS"
}

variable "db_username" {
  description = "Nom d'utilisateur administrateur / applicatif pour Amazon RDS MySQL"
  type        = string
  default     = "nodeapp"
}

variable "db_password" {
  description = "Mot de passe de la base de données Amazon RDS MySQL"
  type        = string
  sensitive   = true
  default     = "student12"
}

variable "db_instance_class" {
  description = "Classe d'instance Amazon RDS MySQL"
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Stockage alloué en Go pour l'instance Amazon RDS"
  type        = number
  default     = 20
}

variable "db_engine_version" {
  description = "Version du moteur MySQL pour Amazon RDS"
  type        = string
  default     = "8.0"
}

# --- Secrets Manager & IAM ---

variable "secret_name" {
  description = "Nom du secret dans AWS Secrets Manager (Mydbsecret attendu par l'application)"
  type        = string
  default     = "Mydbsecret"
}

variable "iam_instance_profile_name" {
  description = "Nom d'un Instance Profile IAM existant (ex: LabInstanceProfile en AWS Academy). Laisser null pour créer un rôle IAM dédié."
  type        = string
  default     = null
}

# --- AWS Cloud9 ---

variable "enable_cloud9" {
  description = "Déployer un environnement AWS Cloud9 pour exécuter l'AWS CLI et les scripts de migration"
  type        = bool
  default     = true
}

variable "cloud9_instance_type" {
  description = "Type d'instance EC2 utilisé par l'environnement AWS Cloud9"
  type        = string
  default     = "t3.small"
}

variable "cloud9_image_id" {
  description = "Image système de l'environnement AWS Cloud9"
  type        = string
  default     = "amazonlinux-2023-x86_64"
}
