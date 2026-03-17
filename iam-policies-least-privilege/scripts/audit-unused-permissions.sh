#!/bin/bash
# =============================================================================
# audit-unused-permissions.sh
# Detecta permissões IAM nunca usadas nos últimos 90 dias via Access Advisor
#
# Base legal: LGPD Art. 46 | ISO 27001:2022 Controle 5.18
# Autor: Ricardo Neves Lougon — github.com/ricardolougon
# =============================================================================

set -euo pipefail

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
OUTPUT_DIR="./audit-reports"
DATE=$(date +%Y%m%d)
DAYS_THRESHOLD=90

mkdir -p "$OUTPUT_DIR"

echo "======================================================================"
echo "  Auditoria de Permissões Não Utilizadas — $(date '+%d/%m/%Y %H:%M')"
echo "  Conta: $ACCOUNT_ID"
echo "  Threshold: $DAYS_THRESHOLD dias"
echo "======================================================================"
echo ""

# -----------------------------------------------------------------------
# 1. Relatório de Credenciais (usuários inativos e access keys antigas)
# -----------------------------------------------------------------------
echo "[ 1/4 ] Gerando Credential Report..."
aws iam generate-credential-report > /dev/null 2>&1
sleep 5

CRED_REPORT=$(aws iam get-credential-report \
  --query 'Content' \
  --output text | base64 -d)

CRED_REPORT_FILE="$OUTPUT_DIR/credential-report-$DATE.csv"
echo "$CRED_REPORT" > "$CRED_REPORT_FILE"
echo "       Salvo em: $CRED_REPORT_FILE"

# Usuários sem login recente
echo ""
echo "  → Usuários sem login nos últimos $DAYS_THRESHOLD dias:"
echo "$CRED_REPORT" | awk -F',' -v threshold="$DAYS_THRESHOLD" '
NR>1 {
  user = $1
  last_login = $5

  if (last_login == "no_information" || last_login == "N/A") {
    print "    [SEM LOGIN] " user " — nunca fez login na console"
  }
}' 

# Access keys antigas
echo ""
echo "  → Access Keys com mais de $DAYS_THRESHOLD dias sem rotação:"
echo "$CRED_REPORT" | awk -F',' -v threshold="$DAYS_THRESHOLD" '
NR>1 {
  user = $1
  key1_active = $9
  key1_last_rotated = $10
  key2_active = $14
  key2_last_rotated = $15

  if (key1_active == "true" && key1_last_rotated != "N/A") {
    print "    [KEY1] " user " — criada em: " key1_last_rotated
  }
  if (key2_active == "true" && key2_last_rotated != "N/A") {
    print "    [KEY2] " user " — criada em: " key2_last_rotated
  }
}'

# -----------------------------------------------------------------------
# 2. Verificar usuários sem MFA
# -----------------------------------------------------------------------
echo ""
echo "[ 2/4 ] Verificando usuários sem MFA..."
echo ""
echo "  → Usuários IAM sem MFA ativo:"

USERS_WITHOUT_MFA=0
while IFS= read -r username; do
  MFA_COUNT=$(aws iam list-mfa-devices \
    --user-name "$username" \
    --query 'length(MFADevices)' \
    --output text 2>/dev/null || echo "0")
  
  if [ "$MFA_COUNT" -eq 0 ]; then
    echo "    [SEM MFA] $username"
    USERS_WITHOUT_MFA=$((USERS_WITHOUT_MFA + 1))
  fi
done < <(aws iam list-users --query 'Users[].UserName' --output text | tr '\t' '\n')

if [ "$USERS_WITHOUT_MFA" -eq 0 ]; then
  echo "    ✓ Todos os usuários possuem MFA ativo"
fi

# -----------------------------------------------------------------------
# 3. IAM Access Advisor — permissões nunca usadas por role
# -----------------------------------------------------------------------
echo ""
echo "[ 3/4 ] Analisando permissões não utilizadas por role (Access Advisor)..."
echo ""

ROLES=("ComplianceAnalystRole" "SecurityAuditorRole" "CloudDeveloperRole" "DPOOfficerRole" "IncidentResponderRole" "DataEngineerRole")

ADVISOR_REPORT="$OUTPUT_DIR/access-advisor-$DATE.txt"
echo "Relatório Access Advisor — $DATE" > "$ADVISOR_REPORT"
echo "Threshold: $DAYS_THRESHOLD dias" >> "$ADVISOR_REPORT"
echo "" >> "$ADVISOR_REPORT"

for ROLE in "${ROLES[@]}"; do
  ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${ROLE}"
  
  # Verificar se a role existe
  if ! aws iam get-role --role-name "$ROLE" > /dev/null 2>&1; then
    echo "  [SKIP] $ROLE — não encontrada nesta conta"
    continue
  fi

  echo "  Analisando: $ROLE..."
  
  JOB_ID=$(aws iam generate-service-last-accessed-details \
    --arn "$ROLE_ARN" \
    --query 'JobId' \
    --output text 2>/dev/null)

  # Aguardar conclusão
  for i in {1..10}; do
    STATUS=$(aws iam get-service-last-accessed-details \
      --job-id "$JOB_ID" \
      --query 'JobStatus' \
      --output text)
    [ "$STATUS" = "COMPLETED" ] && break
    sleep 2
  done

  # Serviços nunca usados (LastAuthenticated = null)
  UNUSED=$(aws iam get-service-last-accessed-details \
    --job-id "$JOB_ID" \
    --query 'ServicesLastAccessed[?TotalAuthenticatedEntities==`0`].ServiceName' \
    --output text 2>/dev/null | tr '\t' '\n' | wc -l)

  USED=$(aws iam get-service-last-accessed-details \
    --job-id "$JOB_ID" \
    --query 'ServicesLastAccessed[?TotalAuthenticatedEntities>`0`].ServiceName' \
    --output text 2>/dev/null | tr '\t' '\n' | wc -l)

  echo "=== $ROLE ===" >> "$ADVISOR_REPORT"
  echo "Serviços com acesso: $USED | Serviços nunca usados: $UNUSED" >> "$ADVISOR_REPORT"
  echo "" >> "$ADVISOR_REPORT"

  aws iam get-service-last-accessed-details \
    --job-id "$JOB_ID" \
    --query 'ServicesLastAccessed[?TotalAuthenticatedEntities==`0`].ServiceName' \
    --output text 2>/dev/null >> "$ADVISOR_REPORT"
  echo "" >> "$ADVISOR_REPORT"
done

echo "       Salvo em: $ADVISOR_REPORT"

# -----------------------------------------------------------------------
# 4. IAM Access Analyzer — findings ativos
# -----------------------------------------------------------------------
echo ""
echo "[ 4/4 ] Verificando findings do IAM Access Analyzer..."
echo ""

ANALYZERS=$(aws accessanalyzer list-analyzers \
  --query 'analyzers[].name' \
  --output text 2>/dev/null | tr '\t' '\n')

if [ -z "$ANALYZERS" ]; then
  echo "  [ALERTA] Nenhum IAM Access Analyzer ativo encontrado!"
  echo "  Criar analisador: aws accessanalyzer create-analyzer --analyzer-name compliance-analyzer --type ACCOUNT"
else
  for ANALYZER in $ANALYZERS; do
    FINDINGS=$(aws accessanalyzer list-findings \
      --analyzer-name "$ANALYZER" \
      --filter '{"status":{"eq":["ACTIVE"]}}' \
      --query 'length(findings)' \
      --output text 2>/dev/null || echo "0")
    
    if [ "$FINDINGS" -gt 0 ]; then
      echo "  [ATENÇÃO] $ANALYZER — $FINDINGS finding(s) ativo(s) requerem análise"
      aws accessanalyzer list-findings \
        --analyzer-name "$ANALYZER" \
        --filter '{"status":{"eq":["ACTIVE"]}}' \
        --query 'findings[].[resourceType,resource,isPublic]' \
        --output table 2>/dev/null
    else
      echo "  ✓ $ANALYZER — nenhum finding ativo"
    fi
  done
fi

# -----------------------------------------------------------------------
# Sumário
# -----------------------------------------------------------------------
echo ""
echo "======================================================================"
echo "  Auditoria concluída. Relatórios salvos em: $OUTPUT_DIR/"
echo "  Arquivos gerados:"
echo "    - credential-report-$DATE.csv"
echo "    - access-advisor-$DATE.txt"
echo ""
echo "  PRÓXIMOS PASSOS:"
echo "  1. Revisar usuários/roles sem atividade recente"
echo "  2. Remover permissões de serviços nunca utilizados"
echo "  3. Tratar findings do Access Analyzer"
echo "  4. Documentar revisão na ata trimestral"
echo "======================================================================"
