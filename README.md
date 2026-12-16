# Projet Capstone AWS — Phases 1, 2 & 3 (Terraform)

Ce dépôt contient l'infrastructure Terraform modulaire couvrant la progression complète jusqu'à la **Phase 3 (Haute disponibilité & Auto Scaling)** :
- **Phase 1** : POC monolithique EC2 + MySQL local (`enable_phase1_poc`).
- **Phase 2** : Découplage vers Amazon RDS MySQL + AWS Secrets Manager (`Mydbsecret`) + Cloud9 (`enable_phase2`).
- **Phase 3** : **Application Load Balancer (ALB)** + **Launch Template** + **Auto Scaling Group** sur 2 zones de disponibilité (`enable_phase3`).

---

## 1. Architecture Phase 3 (Haute disponibilité)

```mermaid
flowchart TB
    User["Utilisateurs / Loadtest (Script-2)"] -->|HTTP :80| ALB["Application Load Balancer<br/>(2 sous-réseaux publics AZ1 & AZ2)"]
    ALB --> ASG["Auto Scaling Group (2 à 4 EC2 Ubuntu)<br/>Launch Template + user_data_phase2"]
    C9["AWS Cloud9<br/>(Public Subnet AZ1)"] -->|loadtest / Script-2| ALB
    C9 -->|mysqldump / mysql Script-3| RDS["Amazon RDS MySQL 8.0<br/>(2 sous-réseaux privés)"]
    ASG -->|IAM Instance Profile<br/>GetSecretValue| SM["AWS Secrets Manager<br/>Secret: Mydbsecret"]
    ASG -->|MySQL :3306| RDS
```

---

## 2. Ce qui a changé par rapport à la Phase 1

### A. Réorganisation des fichiers Terraform

L'ancien fichier monolithique `main.tf` a été découpé par responsabilité tout en **conservant les adresses réseau Phase 1** (`aws_vpc.poc`, `aws_internet_gateway.poc`, `aws_subnet.public`, `aws_route_table.public`) :

| Fichier | Rôle | État vs Phase 1 |
| --- | --- | --- |
| `main.tf` | *(Supprimé)* | Éclaté dans les fichiers spécialisés ci-dessous |
| [providers.tf](providers.tf) | Provider AWS (`~> 6.75`) et `default_tags` (`Project`, `Phase = phase-2`) | Mis à jour |
| [variables.tf](variables.tf) | Flags `enable_phase1_poc` / `enable_phase2`, réseau privé, RDS, Secrets Manager, IAM, Cloud9 | Enrichi |
| [network.tf](network.tf) | Conserve `aws_vpc.poc` + `aws_subnet.public`, ajoute **2 sous-réseaux privés (2 AZ)** pour RDS | Étendu |
| [phase1_poc.tf](phase1_poc.tf) | Conserve l'EC2 Phase 1 (`ubuntu_poc`) et son SG (`poc_sg`) le temps de la migration | Extrait et isolé |
| [security.tf](security.tf) | Security Groups Phase 2 : `app-sg` (HTTP/SSH) et `rds-sg` (`3306` depuis `app-sg` et `public_subnet_cidr`) | Nouveau |
| [iam.tf](iam.tf) | Rôle IAM + Instance Profile autorisant `GetSecretValue` sur `Mydbsecret` (ou `LabInstanceProfile`) | Nouveau |
| [rds.tf](rds.tf) | `aws_db_subnet_group` + `aws_db_instance` MySQL 8.0 Single-AZ privé | Nouveau |
| [secrets.tf](secrets.tf) | Secret `Mydbsecret` dans AWS Secrets Manager (automatise `Script-1`) | Nouveau |
| [alb.tf](alb.tf) | Application Load Balancer, Target Group (health check `/`) et Listener HTTP `80` (Phase 3) | Nouveau (Phase 3) |
| [asg.tf](asg.tf) | Launch Template, Auto Scaling Group (2 AZ) et politique CPU Target Tracking (Phase 3) | Nouveau (Phase 3) |
| [compute.tf](compute.tf) | EC2 isolée Phase 2 (si `enable_phase3 = false`) + environnement AWS Cloud9 | Mis à jour (Phase 3) |
| [outputs.tf](outputs.tf) | Outputs Phase 1 (`phase1_private_ip`, `phase1_app_url`) + Phase 2 (`app_url`, `rds_address`, `cloud9_environment_id`) | Mis à jour |
| [scripts/user_data_phase1.sh.tftpl](scripts/user_data_phase1.sh.tftpl) | Script `user_data` Phase 1 externalisé via `templatefile()` | Nouveau |
| [scripts/user_data_phase2.sh.tftpl](scripts/user_data_phase2.sh.tftpl) | Script `user_data` Phase 2 externalisé via `templatefile()` (équivalent `UserdataScript-phase-3.sh` avec `systemd`) | Nouveau |
| [scripts/init-db.sql](scripts/init-db.sql) | Script SQL de secours si déploiement neuf sans migration | Nouveau |
| [terraform.tfvars.example](terraform.tfvars.example) | Exemple de configuration des variables | Nouveau |

---

### B. Changements techniques détaillés

1. **Réseau mis à jour dans le même VPC (`network.tf`)**
   - Conservation du VPC (`10.10.0.0/16`) et du sous-réseau public (`10.10.1.0/24`).
   - Ajout de **deux sous-réseaux privés** (`10.10.10.0/24` et `10.10.20.0/24`) dans 2 AZ distinctes avec une table de routage privée sans passerelle Internet, afin de créer le `aws_db_subnet_group` requis par Amazon RDS (même en `multi_az = false`).

2. **Sécurité & migration par IP privée (`phase1_poc.tf` & `security.tf`)**
   - `poc_sg` (Phase 1) autorise en plus le port `3306` depuis `10.10.1.0/24` pour que **Cloud9** puisse exécuter `mysqldump` sur l'IP privée de l'EC2 Phase 1 (`phase1_private_ip`), conformément à `Script-3`.
   - `rds-sg` (Phase 2) n'autorise le port `3306` que depuis `app-sg` et `10.10.1.0/24` (Cloud9). RDS n'est pas exposé sur Internet (`publicly_accessible = false`).

3. **Base de données managée Amazon RDS (`rds.tf`)**
   - Remplacement du MySQL local par **Amazon RDS MySQL 8.0** (`db.t3.micro`, 20 Go `gp3`, `multi_az = false`, base `STUDENTS`, utilisateur `nodeapp`).

4. **AWS Secrets Manager & IAM (`secrets.tf` & `iam.tf`)**
   - Suppression des variables `APP_DB_*` en clair sur le serveur web Phase 2.
   - Création du secret **`Mydbsecret`** (équivalent automatisé du `Script-1` de `cloud9-scripts.yml`) avec `host = aws_db_instance.mysql[0].address` (sans `:3306`, tel qu'attendu par `mysql2`).
   - Attribution d'un **IAM Instance Profile** à l'EC2 Phase 2 pour lire `Mydbsecret` (ou `LabInstanceProfile` en AWS Academy).

5. **User Data du serveur web Phase 2 (`scripts/user_data_phase2.sh.tftpl`)**
   - Basé sur `UserdataScript-phase-3.sh` : installe `mysql-client` au lieu de `mysql-server`, ne crée aucune base locale et ne définit que `APP_PORT` dans `admissions-app.service`.
   - Le code fourni dans `code.zip` (`app/config/config.js`) lit `Mydbsecret` dans la région **`us-east-1`** codée en dur : conservez donc `aws_region = "us-east-1"`.

---

## 3. Procédure complète de migration depuis la Phase 1

### Si vous avez déjà un `terraform.tfstate` Phase 1 dans ce dossier
Avant de lancer `terraform apply`, mettez à jour les deux adresses indexées de la Phase 1 dans votre state pour éviter que Terraform ne recrée l'EC2 Phase 1 :
```bash
terraform state mv aws_security_group.poc_sg 'aws_security_group.poc_sg[0]'
terraform state mv aws_instance.ubuntu_poc 'aws_instance.ubuntu_poc[0]'
```

### Étape 1 — Déployer (ou vérifier) la Phase 1
Si la Phase 1 n'est pas encore déployée sur AWS :
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform apply -var="enable_phase1_poc=true" -var="enable_phase2=false" -var="enable_phase3=false"
```
Ouvrez `phase1_app_url` dans votre navigateur et **ajoutez quelques dossiers étudiants** pour avoir des données réelles à migrer.

### Étape 2 — Ajouter l'infrastructure Phase 2 (en gardant la Phase 1 active)
```bash
terraform apply -var="enable_phase1_poc=true" -var="enable_phase2=true" -var="enable_phase3=false"
terraform output
```
Notez `phase1_private_ip`, `rds_address`, `app_url` et `cloud9_environment_id`.

### Étape 3 — Migration manuelle des données via Cloud9 (`Script-3`)
1. Dans la console AWS, ouvrez **Cloud9** → environnement `admissions-capstone-cloud9`.
2. Vérifiez que le client MySQL est installé :
   ```bash
   which mysqldump mysql || sudo dnf install -y mariadb105
   ```
3. Exportez la base `STUDENTS` depuis l'EC2 Phase 1 via son **IP privée** (`phase1_private_ip`) :
   ```bash
   mysqldump -h <phase1_private_ip> -u nodeapp -p --databases STUDENTS > data.sql
   ```
   *(Mot de passe Phase 1 : `student12`.)*
4. Importez le dump dans Amazon RDS (`rds_address`, sans `:3306`) :
   ```bash
   mysql -h <rds_address> -u nodeapp -p STUDENTS < data.sql
   ```
5. Vérifiez le contenu dans RDS :
   ```bash
   mysql -h <rds_address> -u nodeapp -p -e "USE STUDENTS; SELECT * FROM students;"
   ```

### Étape 4 — Tester l'application Phase 2
1. Ouvrez `app_url` dans votre navigateur : les étudiants saisis en Phase 1 doivent apparaître immédiatement.
2. Ajoutez, modifiez et supprimez un enregistrement pour valider la lecture/écriture sur RDS.
3. En cas d'erreur sur l'EC2 Phase 2, inspectez les logs :
   ```bash
   sudo journalctl -u admissions-app.service -n 50 --no-pager
   ```

### Étape 5 — Supprimer l'ancienne EC2 Phase 1 et activer la Phase 3 (ALB + Auto Scaling Group)

1. Désactivez la Phase 1 (`enable_phase1_poc = false`) et activez la Phase 3 (`enable_phase3 = true`) :
   ```bash
   terraform apply -var="enable_phase1_poc=false" -var="enable_phase2=true" -var="enable_phase3=true"
   terraform output
   ```
   *(Vous pouvez aussi déployer directement la Phase 3 avec les valeurs par défaut si vos données RDS sont déjà migrées ou initialisées via `scripts/init-db.sql`.)*

### Étape 6 — Tester l'application derrière l'ALB et lancer le test de charge (`Script-2`)

1. Ouvrez `app_url` (`http://<alb_dns_name>`) dans votre navigateur et vérifiez le bon fonctionnement (affichage, ajout, modification, suppression d'étudiants).
2. Depuis **AWS Cloud9**, installez `loadtest` et lancez le test de charge (`Script-2` de `cloud9-scripts.yml`) :
   ```bash
   npm install -g loadtest
   loadtest --rps 1000 -c 500 -k http://<alb_dns_name>/
   ```
3. Observez dans la console **EC2 → Auto Scaling Groups** le déclenchement de la mise à l'échelle lorsque la charge CPU dépasse `asg_cpu_target_value` (`50 %`). Appuyez sur `Ctrl + C` dans Cloud9 pour arrêter le test de charge.


---

### Étape 7 — Phase 4 : Packaging Docker et push vers Amazon ECR

1. Créez le dépôt ECR avec Terraform (`enable_phase4 = true`) et récupérez son URL :
   ```bash
   terraform apply -var="enable_phase4=true"
   terraform output ecr_repository_url
   ```
2. Testez le conteneur **en local** (avec un MySQL local ou des variables `APP_DB_*`) :
   ```bash
   docker build -t admissions-app:local ./app
   docker run --rm -p 8080:80 \
     -e APP_DB_HOST=host.docker.internal \
     -e APP_DB_USER=nodeapp \
     -e APP_DB_PASSWORD=student12 \
     -e APP_DB_NAME=STUDENTS \
     admissions-app:local
   ```
3. Poussez l'image vers **Amazon ECR** (depuis Cloud9 ou votre poste authentifié AWS) :
   ```bash
   ECR_URL=$(terraform output -raw ecr_repository_url)
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin "${ECR_URL%/*}"
   docker build -t "${ECR_URL}:latest" ./app
   docker push "${ECR_URL}:latest"
   ```
4. Testez sur une instance EC2 dotée d'un profil IAM autorisant ECR + `Mydbsecret` :
   ```bash
   docker run -d -p 80:80 --name admissions-app "${ECR_URL}:latest"
   ```
