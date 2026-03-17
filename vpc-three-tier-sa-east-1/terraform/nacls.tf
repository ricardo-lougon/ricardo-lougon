# =============================================================================
# nacls.tf — Network ACLs (Defesa em Profundidade)
#
# NACLs operam no nível da subnet como firewall stateless.
# Complementam os Security Groups (stateful) — juntos formam defesa em profundidade.
# Base legal: NIST CSF 2.0 PR.AC-5 | ISO 27001:2022 Controle 8.20
# =============================================================================

# =============================================================================
# NACL — SUBNET PÚBLICA
# Aceita: HTTPS/HTTP de entrada, respostas efêmeras de saída
# =============================================================================

resource "aws_network_acl" "public" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  # ENTRADA: HTTPS
  ingress {
    rule_no    = 100
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  # ENTRADA: HTTP (para redirect)
  ingress {
    rule_no    = 110
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  # ENTRADA: portas efêmeras (respostas a conexões de saída do NAT)
  ingress {
    rule_no    = 120
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # SAÍDA: HTTPS para internet (NAT Gateway)
  egress {
    rule_no    = 100
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  # SAÍDA: HTTP para internet (NAT Gateway)
  egress {
    rule_no    = 110
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 80
    to_port    = 80
  }

  # SAÍDA: portas efêmeras para clientes
  egress {
    rule_no    = 120
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # SAÍDA: para camada de aplicação
  egress {
    rule_no    = 130
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.vpc_cidr
    from_port  = var.app_port
    to_port    = var.app_port
  }

  tags = {
    Name  = "${var.project_name}-${var.environment}-nacl-public"
    Layer = "1-public"
  }
}

# =============================================================================
# NACL — SUBNET PRIVADA DE APLICAÇÃO
# Aceita: da camada pública (ALB) e respostas do banco
# Bloqueia: qualquer tráfego direto da internet
# =============================================================================

resource "aws_network_acl" "private_app" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [aws_subnet.private_app_a.id, aws_subnet.private_app_b.id]

  # ENTRADA: do ALB (camada pública)
  ingress {
    rule_no    = 100
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_public_a_cidr
    from_port  = var.app_port
    to_port    = var.app_port
  }

  ingress {
    rule_no    = 101
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_public_b_cidr
    from_port  = var.app_port
    to_port    = var.app_port
  }

  # ENTRADA: respostas efêmeras do banco de dados
  ingress {
    rule_no    = 110
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_a_cidr
    from_port  = 1024
    to_port    = 65535
  }

  ingress {
    rule_no    = 111
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_b_cidr
    from_port  = 1024
    to_port    = 65535
  }

  # ENTRADA: respostas de APIs externas via NAT (portas efêmeras)
  ingress {
    rule_no    = 120
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 1024
    to_port    = 65535
  }

  # SAÍDA: para o banco de dados
  egress {
    rule_no    = 100
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_a_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  egress {
    rule_no    = 101
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_b_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  # SAÍDA: respostas efêmeras para o ALB
  egress {
    rule_no    = 110
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_public_a_cidr
    from_port  = 1024
    to_port    = 65535
  }

  egress {
    rule_no    = 111
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_public_b_cidr
    from_port  = 1024
    to_port    = 65535
  }

  # SAÍDA: HTTPS para internet (via NAT Gateway)
  egress {
    rule_no    = 120
    action     = "allow"
    protocol   = "tcp"
    cidr_block = "0.0.0.0/0"
    from_port  = 443
    to_port    = 443
  }

  tags = {
    Name  = "${var.project_name}-${var.environment}-nacl-private-app"
    Layer = "2-application"
  }
}

# =============================================================================
# NACL — SUBNET PRIVADA DE DADOS
# A mais restritiva: apenas da camada de aplicação, porta do banco
# ZERO tráfego de internet — nem indireto
# LGPD Art. 46 — proteção máxima dos dados pessoais
# =============================================================================

resource "aws_network_acl" "private_data" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = [aws_subnet.private_data_a.id, aws_subnet.private_data_b.id]

  # ENTRADA: somente da camada de aplicação, porta do banco
  ingress {
    rule_no    = 100
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_app_a_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  ingress {
    rule_no    = 101
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_app_b_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  # ENTRADA: replicação Multi-AZ RDS (entre subnets de dados)
  ingress {
    rule_no    = 110
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_a_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  ingress {
    rule_no    = 111
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_b_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  # SAÍDA: respostas efêmeras para a camada de aplicação
  egress {
    rule_no    = 100
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_app_a_cidr
    from_port  = 1024
    to_port    = 65535
  }

  egress {
    rule_no    = 101
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_app_b_cidr
    from_port  = 1024
    to_port    = 65535
  }

  # SAÍDA: replicação Multi-AZ entre subnets de dados
  egress {
    rule_no    = 110
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_a_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  egress {
    rule_no    = 111
    action     = "allow"
    protocol   = "tcp"
    cidr_block = var.subnet_private_data_b_cidr
    from_port  = var.db_port
    to_port    = var.db_port
  }

  # Tudo o mais é bloqueado implicitamente (regra default DENY ALL)

  tags = {
    Name            = "${var.project_name}-${var.environment}-nacl-private-data"
    Layer           = "3-data"
    DataSensitivity = "PII"
    Compliance      = "LGPD-Art46-MaxProtection"
    Note            = "DADOS PESSOAIS — NACL mais restritiva. Zero acesso de internet."
  }
}
