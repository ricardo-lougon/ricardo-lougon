# =============================================================================
# security-groups.tf — Security Groups por camada
#
# Princípio: deny implícito + allow explícito mínimo
# Cada camada só aceita tráfego da camada imediatamente anterior
# Base legal: LGPD Art. 46 | ISO 27001:2022 Controle 8.20
# =============================================================================

# =============================================================================
# SG — LOAD BALANCER (Camada Pública)
# Aceita: HTTPS da internet (443) e HTTP para redirect (80)
# Envia: porta da app para a camada de aplicação apenas
# =============================================================================

resource "aws_security_group" "alb" {
  name        = "${var.project_name}-${var.environment}-sg-alb"
  description = "Load Balancer — aceita HTTPS da internet, envia para aplicacao"
  vpc_id      = aws_vpc.main.id

  # HTTPS da internet
  ingress {
    description = "HTTPS da internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTP da internet — apenas para redirect 301 para HTTPS
  ingress {
    description = "HTTP da internet (redirect para HTTPS)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Saída: somente para a camada de aplicação
  egress {
    description     = "Para camada de aplicacao"
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  tags = {
    Name       = "${var.project_name}-${var.environment}-sg-alb"
    Layer      = "1-public"
    Compliance = "LGPD-Art46"
  }
}

# =============================================================================
# SG — APLICAÇÃO (Camada Privada — App)
# Aceita: porta da app do Load Balancer APENAS
# Envia: porta do banco para a camada de dados + HTTPS via NAT (APIs externas)
# =============================================================================

resource "aws_security_group" "app" {
  name        = "${var.project_name}-${var.environment}-sg-app"
  description = "Aplicacao — aceita do ALB, envia para dados e internet via NAT"
  vpc_id      = aws_vpc.main.id

  # Entrada: somente do ALB
  ingress {
    description     = "Da camada do Load Balancer apenas"
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Saída: banco de dados
  egress {
    description     = "Para camada de dados (banco)"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.data.id]
  }

  # Saída: HTTPS para APIs externas via NAT Gateway
  egress {
    description = "HTTPS para APIs externas via NAT Gateway"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Saída: DNS
  egress {
    description = "DNS"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = {
    Name       = "${var.project_name}-${var.environment}-sg-app"
    Layer      = "2-application"
    Compliance = "LGPD-Art46"
  }
}

# =============================================================================
# SG — DADOS (Camada Privada — Dados)
# Aceita: porta do banco da camada de aplicação APENAS
# Envia: NENHUM tráfego de saída iniciado pelo banco
# Esta é a camada mais restritiva — protege os dados pessoais
# LGPD Art. 46 — proteção técnica de acesso não autorizado a dados pessoais
# =============================================================================

resource "aws_security_group" "data" {
  name        = "${var.project_name}-${var.environment}-sg-data"
  description = "Dados pessoais — aceita SOMENTE da camada de aplicacao. ZERO saida."
  vpc_id      = aws_vpc.main.id

  # Entrada: somente da camada de aplicação
  ingress {
    description     = "Da camada de aplicacao APENAS — LGPD Art. 46"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  # Sem regras de egress = sem saída (comportamento padrão AWS)
  # Intencionalmente vazio — dados pessoais não iniciam conexões

  tags = {
    Name            = "${var.project_name}-${var.environment}-sg-data"
    Layer           = "3-data"
    DataSensitivity = "PII"
    Compliance      = "LGPD-Art46"
    Note            = "DADOS PESSOAIS — zero saida de rede"
  }
}

# =============================================================================
# SG — VPC ENDPOINTS (Interface Endpoints)
# Permite que a camada de aplicação acesse serviços AWS via PrivateLink
# sem passar pela internet — LGPD Art. 33
# =============================================================================

resource "aws_security_group" "vpc_endpoints" {
  name        = "${var.project_name}-${var.environment}-sg-vpc-endpoints"
  description = "VPC Endpoints — PrivateLink para servicos AWS sem internet"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "HTTPS da camada de aplicacao para servicos AWS via PrivateLink"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  tags = {
    Name       = "${var.project_name}-${var.environment}-sg-vpc-endpoints"
    Compliance = "LGPD-Art33-SemTransferenciaInternacional"
  }
}

# =============================================================================
# SG — BASTION HOST (Acesso administrativo — opcional)
# Se necessário acesso SSH/RDP para manutenção, usar Session Manager (preferível)
# Esta SG é criada mas não associada por padrão
# Recomendação: usar AWS Systems Manager Session Manager em vez de bastion
# =============================================================================

resource "aws_security_group" "bastion" {
  name        = "${var.project_name}-${var.environment}-sg-bastion"
  description = "Bastion host — preferir SSM Session Manager. Acesso SSH restrito por IP."
  vpc_id      = aws_vpc.main.id

  # ATENÇÃO: Nunca usar 0.0.0.0/0 para SSH
  # Configurar com o IP do escritório ou usar SSM Session Manager (sem SG de entrada)
  # ingress {
  #   from_port   = 22
  #   to_port     = 22
  #   protocol    = "tcp"
  #   cidr_blocks = ["IP_DO_ESCRITORIO/32"]
  # }

  egress {
    description     = "SSH para camada de aplicacao"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  tags = {
    Name  = "${var.project_name}-${var.environment}-sg-bastion"
    Note  = "Preferir SSM Session Manager — sem necessidade de porta 22 aberta"
    Layer = "1-public"
  }
}
