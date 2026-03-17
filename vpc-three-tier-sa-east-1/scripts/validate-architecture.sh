#!/bin/bash
# =============================================================================
# validate-architecture.sh
# Valida se a arquitetura VPC está conforme os requisitos LGPD/BCB
#
# Uso: ./validate-architecture.sh --vpc-id vpc-xxxxxxxxxx [--region sa-east-1]
# Autor: Ricardo Neves Lougon — github.com/ricardolougon
# =============================================================================

set -euo pipefail

VPC_ID=""
REGION="sa-east-1"
PASS=0; FAIL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --vpc-id)  VPC_ID="$2"; shift 2 ;;
    --region)  REGION="$2"; shift 2 ;;
    *) echo "Uso: $0 --vpc-id vpc-xxx [--region sa-east-1]"; exit 1 ;;
  esac
done

[ -z "$VPC_ID" ] && { echo "ERRO: --vpc-id obrigatório"; exit 1; }

check() {
  local DESC="$1"; local RESULT="$2"; local EXPECTED="$3"
  if echo "$RESULT" | grep -qE "$EXPECTED"; then
    echo "  ✓  $DESC"; PASS=$((PASS+1))
  else
    echo "  ✗  $DESC"; echo "     Obtido: ${RESULT:0:100}"; FAIL=$((FAIL+1))
  fi
}

echo "======================================================================"
echo "  Validação de Arquitetura VPC — LGPD + BCB 4.893"
echo "  VPC: $VPC_ID | Região: $REGION"
echo "======================================================================"
echo ""

# --- Região ---
echo "[ Residência de Dados — LGPD Art. 33 + BCB 4.893 Art. 4º III ]"
check "Região é sa-east-1" "$REGION" "^sa-east-1$"
echo ""

# --- Flow Logs ---
echo "[ Flow Logs — LGPD Art. 48 + BCB 4.893 Art. 4º VI ]"
FL=$(aws ec2 describe-flow-logs --region "$REGION" \
  --filter "Name=resource-id,Values=$VPC_ID" \
  --query 'FlowLogs[?TrafficType==`ALL`].TrafficType' \
  --output text 2>/dev/null)
check "Flow Logs ALL ativos na VPC" "$FL" "ALL"
echo ""

# --- Subnets sem rota para internet ---
echo "[ Subnets de Dados sem Rota Internet — LGPD Art. 46 ]"
ROUTE_TABLES=$(aws ec2 describe-route-tables --region "$REGION" \
  --filters "Name=vpc-id,Values=$VPC_ID" "Name=tag:Layer,Values=3-data" \
  --query 'RouteTables[].Routes[].GatewayId' \
  --output text 2>/dev/null)

if echo "$ROUTE_TABLES" | grep -qE "igw-|nat-"; then
  echo "  ✗  Subnets de dados com rota para internet detectada — VIOLAÇÃO LGPD Art. 46"
  FAIL=$((FAIL+1))
else
  echo "  ✓  Subnets de dados sem rota para internet"
  PASS=$((PASS+1))
fi
echo ""

# --- VPC Endpoints ---
echo "[ VPC Endpoints — LGPD Art. 33 ]"
ENDPOINTS=$(aws ec2 describe-vpc-endpoints --region "$REGION" \
  --filters "Name=vpc-id,Values=$VPC_ID" "Name=state,Values=available" \
  --query 'VpcEndpoints[].ServiceName' \
  --output text 2>/dev/null)
check "VPC Endpoint S3 ativo" "$ENDPOINTS" "s3"
check "VPC Endpoint KMS ativo" "$ENDPOINTS" "kms"
check "VPC Endpoint Secrets Manager ativo" "$ENDPOINTS" "secretsmanager"
echo ""

# --- Security Groups: banco de dados não exposto ---
echo "[ Security Groups — Banco não exposto à internet — LGPD Art. 46 ]"
EXPOSED_DB=$(aws ec2 describe-security-groups --region "$REGION" \
  --filters "Name=vpc-id,Values=$VPC_ID" \
  --query 'SecurityGroups[?IpPermissions[?contains(`[5432,3306,1433,27017]`,to_string(FromPort)) && IpRanges[?CidrIp==`0.0.0.0/0`]]].GroupId' \
  --output text 2>/dev/null)
if [ -z "$EXPOSED_DB" ]; then
  echo "  ✓  Nenhum Security Group expõe porta de banco à internet"
  PASS=$((PASS+1))
else
  echo "  ✗  Security Group(s) com banco exposto: $EXPOSED_DB — VIOLAÇÃO LGPD Art. 46"
  FAIL=$((FAIL+1))
fi
echo ""

# --- Sumário ---
TOTAL=$((PASS+FAIL))
PCT=$(( TOTAL > 0 ? PASS*100/TOTAL : 0 ))
echo "======================================================================"
echo "  RESULTADO: $PASS/$TOTAL verificações conformes ($PCT%)"
echo ""
if [ "$FAIL" -eq 0 ]; then
  echo "  ✅ Arquitetura CONFORME com requisitos LGPD/BCB"
else
  echo "  🚨 $FAIL verificação(ões) com falha — remediar antes de ir para produção"
fi
echo "======================================================================"

exit $FAIL
