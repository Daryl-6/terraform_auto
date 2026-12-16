data "aws_availability_zones" "available" {
  state = "available"
}
resource "aws_vpc" "poc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "poc" {
  vpc_id = aws_vpc.poc.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.poc.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.poc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.poc.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "poc_sg" {
  name        = "${var.project_name}-sg"
  description = "Allow SSH (22) and HTTP app port for Phase 1 POC"
  vpc_id      = aws_vpc.poc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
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
    Name = "${var.project_name}-sg"
  }
}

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

resource "aws_instance" "ubuntu_poc" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.poc_sg.id]

  user_data = <<-EOF
    #!/bin/bash -xe
    export DEBIAN_FRONTEND=noninteractive
    apt update -y
    apt install -y nodejs unzip wget npm mysql-server

    wget -q https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACCAP1-1-91571/1-lab-capstone-project-1/code.zip -P /home/ubuntu
    cd /home/ubuntu
    unzip -o code.zip -x "resources/codebase_partner/node_modules/*"
    cd /home/ubuntu/resources/codebase_partner
    npm install aws aws-sdk

    systemctl enable mysql
    service mysql restart

    mysql -u root -e "CREATE USER IF NOT EXISTS 'nodeapp'@'%' IDENTIFIED WITH mysql_native_password BY 'student12';"
    mysql -u root -e "GRANT ALL PRIVILEGES ON *.* TO 'nodeapp'@'%';"
    mysql -u root -e "CREATE DATABASE IF NOT EXISTS STUDENTS;"
    mysql -u root -e "USE STUDENTS; CREATE TABLE IF NOT EXISTS students(
      id INT NOT NULL AUTO_INCREMENT,
      name VARCHAR(255) NOT NULL,
      address VARCHAR(255) NOT NULL,
      city VARCHAR(255) NOT NULL,
      state VARCHAR(255) NOT NULL,
      email VARCHAR(255) NOT NULL,
      phone VARCHAR(100) NOT NULL,
      PRIMARY KEY (id)
    );"

    sed -i 's/.*bind-address.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf
    service mysql restart

    LOCAL_IP=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)

    cat <<SERVICE > /etc/systemd/system/admissions-poc.service
    [Unit]
    Description=Admissions POC Node App
    After=network.target mysql.service
    Requires=mysql.service

    [Service]
    Type=simple
    WorkingDirectory=/home/ubuntu/resources/codebase_partner
    Environment=APP_DB_HOST=$LOCAL_IP
    Environment=APP_DB_USER=nodeapp
    Environment=APP_DB_PASSWORD=student12
    Environment=APP_DB_NAME=STUDENTS
    Environment=APP_PORT=${var.app_port}
    ExecStart=/usr/bin/npm start
    Restart=always
    RestartSec=5

    [Install]
    WantedBy=multi-user.target
    SERVICE

    systemctl daemon-reload
    systemctl enable --now admissions-poc.service
  EOF

  tags = {
    Name = "${var.project_name}-ubuntu"
  }
}