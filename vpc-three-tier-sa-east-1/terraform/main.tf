# =============================================================================
# main.tf — VPC Three-Tier sa-east-1
#
# Arquitetura de referência para ambientes com dados pessoais (LGPD)
# Decisões de design documentadas em docs/decisoes-de-design.md
#
# Base legal: LGPD Art. 33, 46 | Res. BCB 4.893/2021 Art. 4º III
# Autor: Ricardo Neves Lougon — github.com/ricardolougon
# =============================================================================

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  # Garantir que todos os recursos sejam criados em sa-east-1
  # LGPD Art. 33 + BCB 4.893 Art. 4º III — residência de dados em território nacional
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Compliance  = "LGPD-BCB4893"
      Owner       = var.owner
    }
  }
}

# =============================================================================
# VPC PRINCIPAL
# =============================================================================

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-vpc"
    Description = "VPC principal — dados pessoais somente em subnets privadas"
  }
}

# =============================================================================
# INTERNET GATEWAY
# Apenas para a camada pública (ALB e NAT Gateway)
# =============================================================================

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-${var.environment}-igw"
  }
}

# =============================================================================
# SUBNETS PÚBLICAS (Camada 1)
# Uso: ALB, NAT Gateway APENAS
# Dados pessoais NUNCA devem residir nesta camada
# LGPD Art. 46 — proteção de acesso não autorizado
# =============================================================================

resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_public_a_cidr
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = false  # IPs públicos somente onde necessário

  tags = {
    Name  = "${var.project_name}-${var.environment}-public-a"
    Tier  = "public"
    Layer = "1-load-balancer"
    Note  = "SEM dados pessoais — apenas ALB e NAT GW"
  }
}

resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.subnet_public_b_cidr
  availability_zone       = "${var.aws_region}b"
  map_public_ip_on_launch = false

  tags = {
    Name  = "${var.project_name}-${var.environment}-public-b"
    Tier  = "public"
    Layer = "1-load-balancer"
    Note  = "SEM dados pessoais — apenas ALB e NAT GW"
  }
}

# =============================================================================
# SUBNETS PRIVADAS — APLICAÇÃO (Camada 2)
# Uso: EC2, ECS, Lambda — lógica de negócio
# Sem acesso direto da internet (apenas via ALB)
# Acesso de saída via NAT Gateway (para APIs externas se necessário)
# =============================================================================

resource "aws_subnet" "private_app_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.subnet_private_app_a_cidr
  availability_zone = "${var.aws_region}a"

  tags = {
    Name  = "${var.project_name}-${var.environment}-private-app-a"
    Tier  = "private"
    Layer = "2-application"
    Note  = "Camada de aplicação — sem acesso direto da internet"
  }
}

resource "aws_subnet" "private_app_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.subnet_private_app_b_cidr
  availability_zone = "${var.aws_region}b"

  tags = {
    Name  = "${var.project_name}-${var.environment}-private-app-b"
    Tier  = "private"
    Layer = "2-application"
    Note  = "Camada de aplicação — sem acesso direto da internet"
  }
}

# =============================================================================
# SUBNETS PRIVADAS — DADOS (Camada 3)
# Uso: RDS, ElastiCache, DynamoDB via VPC Endpoint
# SEM rota para internet (nem via NAT Gateway)
# LGPD Art. 46 — dados pessoais protegidos de qualquer acesso externo
# =============================================================================

resource "aws_subnet" "private_data_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.subnet_private_data_a_cidr
  availability_zone = "${var.aws_region}a"

  tags = {
    Name         = "${var.project_name}-${var.environment}-private-data-a"
    Tier         = "private"
    Layer        = "3-data"
    DataSensitivity = "PII"
    Compliance   = "LGPD-Art46"
    Note         = "DADOS PESSOAIS — acesso somente da camada de aplicação"
  }
}

resource "aws_subnet" "private_data_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.subnet_private_data_b_cidr
  availability_zone = "${var.aws_region}b"

  tags = {
    Name         = "${var.project_name}-${var.environment}-private-data-b"
    Tier         = "private"
    Layer        = "3-data"
    DataSensitivity = "PII"
    Compliance   = "LGPD-Art46"
    Note         = "DADOS PESSOAIS — acesso somente da camada de aplicação"
  }
}

# =============================================================================
# NAT GATEWAYS
# Permite que a camada de aplicação acesse a internet (ex: APIs externas)
# SEM expor a camada de aplicação diretamente
# A camada de dados NÃO tem rota para o NAT Gateway
# =============================================================================

resource "aws_eip" "nat_a" {
  domain = "vpc"
  tags = {
    Name = "${var.project_name}-${var.environment}-nat-eip-a"
  }
}

resource "aws_eip" "nat_b" {
  domain = "vpc"
  tags = {
    Name = "${var.project_name}-${var.environment}-nat-eip-b"
  }
}

resource "aws_nat_gateway" "a" {
  allocation_id = aws_eip.nat_a.id
  subnet_id     = aws_subnet.public_a.id
  depends_on    = [aws_internet_gateway.main]

  tags = {
    Name = "${var.project_name}-${var.environment}-nat-a"
  }
}

resource "aws_nat_gateway" "b" {
  allocation_id = aws_eip.nat_b.id
  subnet_id     = aws_subnet.public_b.id
  depends_on    = [aws_internet_gateway.main]

  tags = {
    Name = "${var.project_name}-${var.environment}-nat-b"
  }
}

# =============================================================================
# ROUTE TABLES
# =============================================================================

# Pública: rota para Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-rt-public"
  }
}

resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

# Aplicação AZ-A: rota para NAT Gateway (saída para internet via NAT)
resource "aws_route_table" "private_app_a" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.a.id
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-rt-private-app-a"
  }
}

resource "aws_route_table_association" "private_app_a" {
  subnet_id      = aws_subnet.private_app_a.id
  route_table_id = aws_route_table.private_app_a.id
}

# Aplicação AZ-B: rota para NAT Gateway
resource "aws_route_table" "private_app_b" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.b.id
  }

  tags = {
    Name = "${var.project_name}-${var.environment}-rt-private-app-b"
  }
}

resource "aws_route_table_association" "private_app_b" {
  subnet_id      = aws_subnet.private_app_b.id
  route_table_id = aws_route_table.private_app_b.id
}

# Dados AZ-A: SEM rota para internet — apenas tráfego local e VPC Endpoints
# LGPD Art. 46 — dados pessoais isolados de qualquer caminho para a internet
resource "aws_route_table" "private_data_a" {
  vpc_id = aws_vpc.main.id

  # Intencionalmente sem rota 0.0.0.0/0
  # Dados pessoais NUNCA devem ter caminho para a internet

  tags = {
    Name       = "${var.project_name}-${var.environment}-rt-private-data-a"
    Compliance = "LGPD-Art46-SemRotaInternet"
  }
}

resource "aws_route_table_association" "private_data_a" {
  subnet_id      = aws_subnet.private_data_a.id
  route_table_id = aws_route_table.private_data_a.id
}

# Dados AZ-B: SEM rota para internet
resource "aws_route_table" "private_data_b" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name       = "${var.project_name}-${var.environment}-rt-private-data-b"
    Compliance = "LGPD-Art46-SemRotaInternet"
  }
}

resource "aws_route_table_association" "private_data_b" {
  subnet_id      = aws_subnet.private_data_b.id
  route_table_id = aws_route_table.private_data_b.id
}
