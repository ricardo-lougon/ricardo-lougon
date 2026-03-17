# =============================================================================
# variables.tf — Variáveis configuráveis
# =============================================================================

variable "aws_region" {
  description = "Região AWS. DEVE ser sa-east-1 para conformidade com LGPD Art. 33 e BCB 4.893 Art. 4º III"
  type        = string
  default     = "sa-east-1"

  validation {
    condition     = var.aws_region == "sa-east-1"
    error_message = "LGPD Art. 33 e BCB 4.893 Art. 4º III exigem que dados pessoais permaneçam em território nacional. Use sa-east-1 (São Paulo)."
  }
}

variable "project_name" {
  description = "Nome do projeto — usado como prefixo em todos os recursos"
  type        = string

  validation {
    condition     = length(var.project_name) <= 20 && can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "project_name deve ter no máximo 20 caracteres e conter apenas letras minúsculas, números e hífens."
  }
}

variable "environment" {
  description = "Ambiente de deploy"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment deve ser: dev, staging ou prod."
  }
}

variable "owner" {
  description = "Responsável pelo ambiente (e-mail ou nome do time)"
  type        = string
}

# =============================================================================
# CIDR Blocks
# =============================================================================

variable "vpc_cidr" {
  description = "CIDR block da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_public_a_cidr" {
  description = "CIDR da subnet pública na AZ-A (ALB e NAT Gateway)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "subnet_public_b_cidr" {
  description = "CIDR da subnet pública na AZ-B (ALB e NAT Gateway)"
  type        = string
  default     = "10.0.4.0/24"
}

variable "subnet_private_app_a_cidr" {
  description = "CIDR da subnet privada de aplicação na AZ-A (EC2/ECS/Lambda)"
  type        = string
  default     = "10.0.2.0/24"
}

variable "subnet_private_app_b_cidr" {
  description = "CIDR da subnet privada de aplicação na AZ-B (EC2/ECS/Lambda)"
  type        = string
  default     = "10.0.5.0/24"
}

variable "subnet_private_data_a_cidr" {
  description = "CIDR da subnet privada de dados na AZ-A (RDS, ElastiCache) — SEM rota para internet"
  type        = string
  default     = "10.0.3.0/24"
}

variable "subnet_private_data_b_cidr" {
  description = "CIDR da subnet privada de dados na AZ-B (RDS standby) — SEM rota para internet"
  type        = string
  default     = "10.0.6.0/24"
}

# =============================================================================
# Flow Logs
# =============================================================================

variable "flow_logs_retention_days" {
  description = "Retenção dos VPC Flow Logs em dias. BCB 4.893 exige 5 anos (1825 dias). LGPD recomenda prazo indeterminado."
  type        = number
  default     = 365  # 1 ano online — mover para Glacier via lifecycle após isso

  validation {
    condition     = var.flow_logs_retention_days >= 90
    error_message = "Retenção mínima de 90 dias. BCB 4.893 exige 5 anos (1825 dias) para logs de segurança."
  }
}

# =============================================================================
# Portas de aplicação
# =============================================================================

variable "app_port" {
  description = "Porta da aplicação na camada privada (ex: 8080, 3000)"
  type        = number
  default     = 8080
}

variable "db_port" {
  description = "Porta do banco de dados (PostgreSQL=5432, MySQL=3306, MSSQL=1433)"
  type        = number
  default     = 5432
}
