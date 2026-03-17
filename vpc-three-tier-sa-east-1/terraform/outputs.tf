# =============================================================================
# outputs.tf — Valores exportados para uso em outros módulos
# =============================================================================

output "vpc_id" {
  description = "ID da VPC principal"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block da VPC"
  value       = aws_vpc.main.cidr_block
}

# Subnets públicas
output "subnet_public_ids" {
  description = "IDs das subnets públicas (ALB, NAT Gateway)"
  value       = [aws_subnet.public_a.id, aws_subnet.public_b.id]
}

# Subnets privadas de aplicação
output "subnet_private_app_ids" {
  description = "IDs das subnets privadas de aplicação (EC2, ECS, Lambda)"
  value       = [aws_subnet.private_app_a.id, aws_subnet.private_app_b.id]
}

# Subnets privadas de dados
output "subnet_private_data_ids" {
  description = "IDs das subnets privadas de dados (RDS, ElastiCache) — dados pessoais"
  value       = [aws_subnet.private_data_a.id, aws_subnet.private_data_b.id]
}

# Security Groups
output "sg_alb_id" {
  description = "Security Group do Load Balancer"
  value       = aws_security_group.alb.id
}

output "sg_app_id" {
  description = "Security Group da camada de aplicação"
  value       = aws_security_group.app.id
}

output "sg_data_id" {
  description = "Security Group da camada de dados (dados pessoais)"
  value       = aws_security_group.data.id
}

output "sg_vpc_endpoints_id" {
  description = "Security Group dos VPC Endpoints (PrivateLink)"
  value       = aws_security_group.vpc_endpoints.id
}

# VPC Endpoints
output "vpc_endpoint_s3_id" {
  description = "ID do VPC Endpoint para S3"
  value       = aws_vpc_endpoint.s3.id
}

output "vpc_endpoint_kms_dns" {
  description = "DNS do VPC Endpoint para KMS (PrivateLink)"
  value       = aws_vpc_endpoint.kms.dns_entry
}

# NAT Gateway IPs (para whitelist em parceiros externos)
output "nat_gateway_public_ips" {
  description = "IPs públicos dos NAT Gateways (para whitelist em APIs de parceiros)"
  value       = [aws_eip.nat_a.public_ip, aws_eip.nat_b.public_ip]
}

# Informações de conformidade
output "compliance_summary" {
  description = "Resumo de conformidade da arquitetura"
  value = {
    regiao                      = var.aws_region
    dados_pessoais_em_subnet_publica = false
    flow_logs_ativos            = true
    vpc_endpoints_s3            = true
    vpc_endpoints_kms           = true
    multi_az                    = true
    retenção_logs_dias          = var.flow_logs_retention_days
    base_legal_principal        = "LGPD Art. 33, 46, 48 | BCB 4.893 Art. 4º III, IV, VI"
  }
}
