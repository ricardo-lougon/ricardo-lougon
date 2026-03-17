# =============================================================================
# flow-logs.tf — VPC Flow Logs
#
# Registra todo o tráfego de rede — OBRIGATÓRIO para resposta a incidentes.
# Sem Flow Logs, é impossível rastrear o vetor de um ataque e cumprir
# o dever de notificação fundamentada à ANPD (LGPD Art. 48).
#
# Base legal: LGPD Art. 48 | Res. BCB 4.893/2021 Art. 4º VI | Marco Civil Art. 13
# =============================================================================

# IAM Role para o Flow Logs escrever no CloudWatch
resource "aws_iam_role" "flow_logs" {
  name = "${var.project_name}-${var.environment}-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "vpc-flow-logs.amazonaws.com"
      }
    }]
  })

  tags = {
    Name       = "${var.project_name}-${var.environment}-flow-logs-role"
    Compliance = "LGPD-Art48-RastreabilidadeIncidentes"
  }
}

resource "aws_iam_role_policy" "flow_logs" {
  name = "flow-logs-cloudwatch-policy"
  role = aws_iam_role.flow_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ]
      Resource = "*"
    }]
  })
}

# CloudWatch Log Group para os Flow Logs
resource "aws_cloudwatch_log_group" "flow_logs" {
  name              = "/aws/vpc/flowlogs/${var.project_name}-${var.environment}"
  retention_in_days = var.flow_logs_retention_days

  tags = {
    Name       = "${var.project_name}-${var.environment}-flow-logs"
    Compliance = "LGPD-Art48-BCB4893Art4VI"
    Note       = "Retenção: ${var.flow_logs_retention_days} dias. BCB 4.893 exige 5 anos total — usar S3 lifecycle após retenção aqui."
  }
}

# =============================================================================
# Flow Logs — capturar TODO o tráfego (ACCEPT + REJECT)
# Registrar REJECT é tão importante quanto ACCEPT:
# tentativas de acesso bloqueadas revelam reconhecimento e tentativas de ataque
# =============================================================================

resource "aws_flow_log" "vpc_all" {
  vpc_id          = aws_vpc.main.id
  traffic_type    = "ALL"
  iam_role_arn    = aws_iam_role.flow_logs.arn
  log_destination = aws_cloudwatch_log_group.flow_logs.arn

  # Formato customizado com campos relevantes para investigação forense
  log_format = "$${version} $${account-id} $${interface-id} $${srcaddr} $${dstaddr} $${srcport} $${dstport} $${protocol} $${packets} $${bytes} $${windowstart} $${windowend} $${action} $${log-status} $${vpc-id} $${subnet-id} $${instance-id} $${tcp-flags} $${flow-direction}"

  tags = {
    Name            = "${var.project_name}-${var.environment}-flow-log-all"
    TrafficType     = "ALL"
    Compliance      = "LGPD-Art48-BCB4893"
    RetentionDays   = var.flow_logs_retention_days
  }
}

# =============================================================================
# Alarme CloudWatch — tráfego suspeito para a camada de dados
# Qualquer acesso à porta do banco de fora da VPC é anomalia grave
# =============================================================================

resource "aws_cloudwatch_metric_alarm" "suspicious_data_layer_access" {
  alarm_name          = "${var.project_name}-${var.environment}-suspicious-data-access"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "RejectedConnections"
  namespace           = "VPCFlowLogs/${var.project_name}"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "ALERTA DE SEGURANÇA: Múltiplas tentativas de acesso rejeitadas na camada de dados pessoais. Investigar imediatamente — possível reconhecimento ou tentativa de acesso não autorizado a dados pessoais (LGPD Art. 46)."
  treat_missing_data  = "notBreaching"

  tags = {
    Name       = "${var.project_name}-${var.environment}-alarm-data-access"
    Compliance = "LGPD-Art46-Art48"
  }
}
