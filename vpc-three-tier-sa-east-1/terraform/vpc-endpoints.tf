# =============================================================================
# vpc-endpoints.tf — VPC Endpoints (AWS PrivateLink)
#
# Tráfego entre a VPC e serviços AWS (S3, KMS, etc.) nunca sai para a internet.
# Sem VPC Endpoints, dados enviados ao S3 ou KMS trafegam pela internet pública
# mesmo dentro da AWS — possível violação do LGPD Art. 33 (transferência internacional).
#
# Base legal: LGPD Art. 33 | Res. BCB 4.893/2021 Art. 4º III e IV
# =============================================================================

# =============================================================================
# S3 Gateway Endpoint — GRATUITO, sempre criar
# Tráfego para S3 nunca sai da rede AWS
# =============================================================================

resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"

  route_table_ids = [
    aws_route_table.private_app_a.id,
    aws_route_table.private_app_b.id,
    aws_route_table.private_data_a.id,
    aws_route_table.private_data_b.id,
  ]

  # Política restritiva: apenas acesso a buckets da própria organização
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AcessoApenasContaPropriaOrganizacao"
        Effect    = "Allow"
        Principal = "*"
        Action    = ["s3:GetObject", "s3:PutObject", "s3:ListBucket", "s3:DeleteObject"]
        Resource  = "*"
        Condition = {
          StringEquals = {
            "aws:PrincipalOrgID" = "SUBSTITUIR_PELO_ORG_ID"
          }
        }
      }
    ]
  })

  tags = {
    Name       = "${var.project_name}-${var.environment}-vpce-s3"
    Compliance = "LGPD-Art33-SemTransferenciaInternacional"
    Cost       = "gratuito"
  }
}

# =============================================================================
# KMS Interface Endpoint
# Chaves criptográficas nunca saem da VPC — LGPD Art. 46 + BCB 4.893 Art. 4º IV
# =============================================================================

resource "aws_vpc_endpoint" "kms" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.kms"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    aws_subnet.private_app_a.id,
    aws_subnet.private_app_b.id,
  ]

  security_group_ids = [aws_security_group.vpc_endpoints.id]

  tags = {
    Name       = "${var.project_name}-${var.environment}-vpce-kms"
    Compliance = "LGPD-Art46-CriptografiaInterna"
  }
}

# =============================================================================
# Secrets Manager Interface Endpoint
# Credenciais de banco nunca trafegam pela internet pública
# =============================================================================

resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    aws_subnet.private_app_a.id,
    aws_subnet.private_app_b.id,
  ]

  security_group_ids = [aws_security_group.vpc_endpoints.id]

  tags = {
    Name       = "${var.project_name}-${var.environment}-vpce-secretsmanager"
    Compliance = "LGPD-Art46"
  }
}

# =============================================================================
# CloudWatch Logs Interface Endpoint
# Logs da aplicação (incluindo dados de tratamento) trafegam internamente
# LGPD Art. 37 — registros de operações de tratamento
# =============================================================================

resource "aws_vpc_endpoint" "cloudwatch_logs" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.logs"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    aws_subnet.private_app_a.id,
    aws_subnet.private_app_b.id,
  ]

  security_group_ids = [aws_security_group.vpc_endpoints.id]

  tags = {
    Name       = "${var.project_name}-${var.environment}-vpce-logs"
    Compliance = "LGPD-Art37-RegistrosTratamento"
  }
}

# =============================================================================
# SSM Interface Endpoint (Systems Manager)
# Permite SSM Session Manager para acesso administrativo sem bastion host
# Alternativa segura ao SSH — sem porta 22 exposta
# =============================================================================

resource "aws_vpc_endpoint" "ssm" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.ssm"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    aws_subnet.private_app_a.id,
    aws_subnet.private_app_b.id,
  ]

  security_group_ids = [aws_security_group.vpc_endpoints.id]

  tags = {
    Name = "${var.project_name}-${var.environment}-vpce-ssm"
    Note = "Habilita SSM Session Manager — sem necessidade de bastion host ou porta 22"
  }
}

resource "aws_vpc_endpoint" "ssm_messages" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.ssmmessages"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    aws_subnet.private_app_a.id,
    aws_subnet.private_app_b.id,
  ]

  security_group_ids = [aws_security_group.vpc_endpoints.id]

  tags = {
    Name = "${var.project_name}-${var.environment}-vpce-ssmmessages"
  }
}

resource "aws_vpc_endpoint" "ec2_messages" {
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.ec2messages"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true

  subnet_ids = [
    aws_subnet.private_app_a.id,
    aws_subnet.private_app_b.id,
  ]

  security_group_ids = [aws_security_group.vpc_endpoints.id]

  tags = {
    Name = "${var.project_name}-${var.environment}-vpce-ec2messages"
  }
}
