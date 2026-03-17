#!/bin/bash
# =============================================================================
# generate-compliance-report.sh
# Gera relatório automatizado de conformidade LGPD/BCB via AWS CLI
#
# Uso: ./generate-compliance-report.sh [--output ARQUIVO] [--region REGIAO]
# Base legal: LGPD Art. 37 | Res. BCB 4.893/2021 Art. 4º VIII
# Autor: Ricardo Neves Lougon — github.com/ricardolougon
# =============================================================================

set -euo pipefail

REGION="sa-east-1"
OUTPUT_FILE="compliance-report-$(date +%Y%m%d-%H%M).txt"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --output) OUTPUT_FILE="$2"; shift 2 ;;
    --region) REGION="$2"; shift 2 ;;
    *) echo "Uso: $0 [--output ARQUIVO] [--region REGIAO]"; exit 1 ;;
  esac
done

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
DATE=$(date '+%d/%m/%Y %H:%M')

write() { echo "$1" | tee -a "$OUTPUT_FILE"; }

> "$OUTPUT_FILE"

write "======================================================================"
write "  RELATÓRIO DE CONFORMIDADE AWS × LGPD"
write "  Conta: $ACCOUNT_ID | Região: $REGION | Data: $DATE"
write "======================================================================"
write ""

PASS=0; FAIL=0; WARN=0

check() {
  local DESC="$1"; local CMD="$2"; local EXPECTED="$3"
  local RESULT
  RESULT=$(eval "$CMD" 2>/dev/null || echo "ERRO")
  if echo "$RESULT" | grep -q "$EXPECTED"; then
    write "  ✓ PASS  $DESC"; PASS=$((PASS+1))
  else
    write "  ✗ FAIL  $DESC (obtido: ${RESULT:0:60})"; FAIL=$((FAIL+1))
  fi
}

# ------ CloudTrail ------
write "--- CloudTrail (LGPD Art. 37) ---"
check "CloudTrail multi-region ativo" \
  "aws cloudtrail describe-trails --region $REGION --query 'trailList[?IsMultiRegionTrail==\`true\`].Name' --output text" \
  "."
check "Validação de integridade de log ativa" \
  "aws cloudtrail describe-trails --region $REGION --query 'trailList[?LogFileValidationEnabled==\`true\`].Name' --output text" \
  "."
write ""

# ------ Config ------
write "--- AWS Config (ISO 27001 8.15) ---"
check "Config Recorder ativo" \
  "aws configservice describe-configuration-recorder-status --region $REGION --query 'ConfigurationRecordersStatus[?recording==\`true\`].name' --output text" \
  "."
write ""

# ------ Security Hub ------
write "--- Security Hub (BCB 4.893 Art. 4º VIII) ---"
check "Security Hub habilitado" \
  "aws securityhub describe-hub --region $REGION --query 'HubArn' --output text" \
  "arn:aws"
write ""

# ------ GuardDuty ------
write "--- GuardDuty (LGPD Art. 48) ---"
GD_DETECTOR=$(aws guardduty list-detectors --region "$REGION" --query 'DetectorIds[0]' --output text 2>/dev/null || echo "")
if [ -n "$GD_DETECTOR" ] && [ "$GD_DETECTOR" != "None" ]; then
  check "GuardDuty ativo" \
    "aws guardduty get-detector --detector-id $GD_DETECTOR --region $REGION --query 'Status' --output text" \
    "ENABLED"
else
  write "  ✗ FAIL  GuardDuty — nenhum detector encontrado"; FAIL=$((FAIL+1))
fi
write ""

# ------ IAM ------
write "--- IAM (LGPD Art. 46 | BCB 4.893 Art. 4º I) ---"
check "Password policy com mínimo de 14 caracteres" \
  "aws iam get-account-password-policy --query 'PasswordPolicy.MinimumPasswordLength' --output text" \
  "1[4-9]\|[2-9][0-9]"
check "Nenhuma access key ativa para a conta root" \
  "aws iam get-account-summary --query 'SummaryMap.AccountAccessKeysPresent' --output text" \
  "^0$"

# Usuários sem MFA
USERS_NO_MFA=0
while IFS= read -r user; do
  MFA=$(aws iam list-mfa-devices --user-name "$user" --query 'length(MFADevices)' --output text 2>/dev/null || echo "0")
  [ "$MFA" -eq 0 ] && USERS_NO_MFA=$((USERS_NO_MFA+1))
done < <(aws iam list-users --query 'Users[].UserName' --output text | tr '\t' '\n')

if [ "$USERS_NO_MFA" -eq 0 ]; then
  write "  ✓ PASS  Todos os usuários IAM com MFA ativo"; PASS=$((PASS+1))
else
  write "  ✗ FAIL  $USERS_NO_MFA usuário(s) sem MFA ativo"; FAIL=$((FAIL+1))
fi
write ""

# ------ S3 ------
write "--- S3 (LGPD Art. 46 | BCB 4.893 Art. 4º IV) ---"
BUCKETS_NO_ENC=0; BUCKETS_PUBLIC=0; TOTAL_BUCKETS=0
while IFS= read -r bucket; do
  [ -z "$bucket" ] && continue
  TOTAL_BUCKETS=$((TOTAL_BUCKETS+1))
  ENC=$(aws s3api get-bucket-encryption --bucket "$bucket" --query 'ServerSideEncryptionConfiguration.Rules[0].ApplyServerSideEncryptionByDefault.SSEAlgorithm' --output text 2>/dev/null || echo "none")
  [ "$ENC" = "none" ] && BUCKETS_NO_ENC=$((BUCKETS_NO_ENC+1))
  PUBLIC=$(aws s3api get-bucket-policy-status --bucket "$bucket" --query 'PolicyStatus.IsPublic' --output text 2>/dev/null || echo "false")
  [ "$PUBLIC" = "true" ] && BUCKETS_PUBLIC=$((BUCKETS_PUBLIC+1))
done < <(aws s3api list-buckets --query 'Buckets[].Name' --output text | tr '\t' '\n')

if [ "$BUCKETS_NO_ENC" -eq 0 ]; then
  write "  ✓ PASS  Todos os $TOTAL_BUCKETS buckets S3 com criptografia"; PASS=$((PASS+1))
else
  write "  ✗ FAIL  $BUCKETS_NO_ENC/$TOTAL_BUCKETS bucket(s) S3 sem criptografia"; FAIL=$((FAIL+1))
fi
if [ "$BUCKETS_PUBLIC" -eq 0 ]; then
  write "  ✓ PASS  Nenhum bucket S3 público"; PASS=$((PASS+1))
else
  write "  ✗ FAIL  $BUCKETS_PUBLIC bucket(s) S3 com política pública"; FAIL=$((FAIL+1))
fi
write ""

# ------ RDS ------
write "--- RDS (LGPD Art. 46 | BCB 4.893 Art. 4º IV) ---"
RDS_NO_ENC=0; RDS_PUBLIC=0; TOTAL_RDS=0
while IFS=$'\t' read -r id encrypted public; do
  [ -z "$id" ] && continue
  TOTAL_RDS=$((TOTAL_RDS+1))
  [ "$encrypted" != "True" ] && RDS_NO_ENC=$((RDS_NO_ENC+1))
  [ "$public" = "True" ] && RDS_PUBLIC=$((RDS_PUBLIC+1))
done < <(aws rds describe-db-instances --region "$REGION" \
  --query 'DBInstances[].[DBInstanceIdentifier,StorageEncrypted,PubliclyAccessible]' \
  --output text 2>/dev/null)

if [ "$TOTAL_RDS" -eq 0 ]; then
  write "  ➖ N/A  Nenhuma instância RDS encontrada"
else
  [ "$RDS_NO_ENC" -eq 0 ] && { write "  ✓ PASS  Todos os $TOTAL_RDS RDS com criptografia"; PASS=$((PASS+1)); } \
    || { write "  ✗ FAIL  $RDS_NO_ENC/$TOTAL_RDS RDS sem criptografia"; FAIL=$((FAIL+1)); }
  [ "$RDS_PUBLIC" -eq 0 ] && { write "  ✓ PASS  Nenhum RDS publicamente acessível"; PASS=$((PASS+1)); } \
    || { write "  ✗ FAIL  $RDS_PUBLIC RDS publicamente acessível"; FAIL=$((FAIL+1)); }
fi
write ""

# ------ VPC Flow Logs ------
write "--- VPC Flow Logs (LGPD Art. 48 | Marco Civil Art. 13) ---"
VPC_NO_LOGS=0; TOTAL_VPC=0
while IFS= read -r vpc_id; do
  [ -z "$vpc_id" ] && continue
  TOTAL_VPC=$((TOTAL_VPC+1))
  FL=$(aws ec2 describe-flow-logs --region "$REGION" \
    --filter "Name=resource-id,Values=$vpc_id" \
    --query 'length(FlowLogs)' --output text 2>/dev/null || echo "0")
  [ "$FL" -eq 0 ] && VPC_NO_LOGS=$((VPC_NO_LOGS+1))
done < <(aws ec2 describe-vpcs --region "$REGION" --query 'Vpcs[].VpcId' --output text | tr '\t' '\n')

if [ "$VPC_NO_LOGS" -eq 0 ]; then
  write "  ✓ PASS  Todas as $TOTAL_VPC VPCs com Flow Logs ativos"; PASS=$((PASS+1))
else
  write "  ✗ FAIL  $VPC_NO_LOGS/$TOTAL_VPC VPC(s) sem Flow Logs"; FAIL=$((FAIL+1))
fi
write ""

# ------ Sumário ------
TOTAL=$((PASS+FAIL))
PCT=$(( TOTAL > 0 ? PASS*100/TOTAL : 0 ))
write "======================================================================"
write "  SUMÁRIO: $PASS/$TOTAL controles conformes ($PCT%)"
write ""
if [ "$FAIL" -eq 0 ]; then
  write "  ✅ RESULTADO: CONFORME — nenhum controle crítico falhou"
elif [ "$FAIL" -le 3 ]; then
  write "  ⚠️  RESULTADO: ATENÇÃO — $FAIL controle(s) requerem remediação"
else
  write "  🚨 RESULTADO: CRÍTICO — $FAIL controles não-conformes, ação imediata necessária"
fi
write ""
write "  Relatório salvo em: $OUTPUT_FILE"
write "======================================================================"
