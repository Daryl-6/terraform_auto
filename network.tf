data "aws_availability_zones" "available" {
  state = "available"
}

# --- VPC et couche publique (AZ 1 conservé depuis Phase 1 + AZ 2 pour ALB/ASG Phase 3) ---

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
    Name = "${var.project_name}-public-subnet-1"
    Tier = "public"
  }
}

resource "aws_subnet" "public_secondary" {
  count = var.enable_phase3 ? 1 : 0

  vpc_id                  = aws_vpc.poc.id
  cidr_block              = var.public_secondary_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-subnet-2"
    Tier = "public"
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

resource "aws_route_table_association" "public_secondary" {
  count = var.enable_phase3 ? 1 : 0

  subnet_id      = aws_subnet.public_secondary[0].id
  route_table_id = aws_route_table.public.id
}

locals {
  public_subnet_ids = var.enable_phase3 ? [
    aws_subnet.public.id,
    aws_subnet.public_secondary[0].id
  ] : [aws_subnet.public.id]
}

# --- Couche privée Phase 2 : Base de données Amazon RDS (2 AZ requises par RDS) ---

resource "aws_subnet" "private" {
  count = var.enable_phase2 ? length(var.private_subnet_cidrs) : 0

  vpc_id                  = aws_vpc.poc.id
  cidr_block              = var.private_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project_name}-private-subnet-${count.index + 1}"
    Tier = "private-db"
  }
}

resource "aws_route_table" "private" {
  count = var.enable_phase2 ? 1 : 0

  vpc_id = aws_vpc.poc.id

  tags = {
    Name = "${var.project_name}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count = var.enable_phase2 ? length(var.private_subnet_cidrs) : 0

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[0].id
}
