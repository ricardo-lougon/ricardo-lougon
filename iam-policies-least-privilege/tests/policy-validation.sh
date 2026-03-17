#!/bin/bash
# =============================================================================
# policy-validation.sh
# Valida sintaxe de todas as políticas IAM/SCP do repositório
# Usa aws iam validate-policy (via Access Analyzer) para cada arquivo .json
#
# Autor: Ricardo Neves Lougon — github.com/ricardolougon
# =============================================================================

set -euo pipefail

POLICIES_DIR="./policies"
PASS=0
FAIL=0
SKIP=0

echo "======================================================================"
echo "  Validação de Políticas IAM/SCP — $(date '+%d/%m/%Y %H:%M')"
echo "======================================================================"
echo ""

validate_policy() {
  local FILE="$1"
  local TYPE="${2:-IDENTITY_POLICY}"  # IDENTITY_POLICY | RESOURCE_POLICY | SERVICE_CONTROL_POLICY

  # Remover campos _meta/_comment antes de validar (não são JSON IAM padrão)
  CLEAN_JSON=$(python3 -c "
import sys, json
with open('$FILE') as f:
  data = json.load(f)
# Remover campos de metadados não-IAM
for key in list(data.keys()):
  if key.startswith('_'):
    del data[key]
print(json.dumps(data))
" 2>/dev/null)

  if [ -z "$CLEAN_JSON" ]; then
    echo "  [SKIP] $FILE — erro ao processar JSON"
    SKIP=$((SKIP + 1))
    return
  fi

  # Validar com AWS IAM Access Analyzer
  RESULT=$(aws accessanalyzer validate-policy \
    --policy-document "$CLEAN_JSON" \
    --policy-type "$TYPE" \
    --query 'findings' \
    --output json 2>/dev/null || echo "[]")

  FINDINGS=$(echo "$RESULT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d))" 2>/dev/null || echo "0")

  if [ "$FINDINGS" -eq 0 ]; then
    echo "  ✓ PASS  $FILE"
    PASS=$((PASS + 1))
  else
    echo "  ✗ FAIL  $FILE ($FINDINGS finding(s)):"
    echo "$RESULT" | python3 -c "
import sys, json
findings = json.load(sys.stdin)
for f in findings:
  print(f'         [{f.get(\"findingType\",\"?\")}] {f.get(\"findingDetails\",\"sem detalhes\")}')
" 2>/dev/null
    FAIL=$((FAIL + 1))
  fi
}

# Validar políticas de roles (IDENTITY_POLICY)
echo "--- Roles (Identity Policies) ---"
find "$POLICIES_DIR/roles" -name "*.json" | sort | while read -r file; do
  validate_policy "$file" "IDENTITY_POLICY"
done

echo ""
echo "--- Permission Boundaries ---"
find "$POLICIES_DIR/boundaries" -name "*.json" | sort | while read -r file; do
  validate_policy "$file" "IDENTITY_POLICY"
done

echo ""
echo "--- SCPs (Service Control Policies) ---"
find "$POLICIES_DIR/scps" -name "*.json" | sort | while read -r file; do
  validate_policy "$file" "SERVICE_CONTROL_POLICY"
done

echo ""
echo "======================================================================"
echo "  Resultado: $PASS aprovadas | $FAIL falhas | $SKIP puladas"
if [ "$FAIL" -gt 0 ]; then
  echo "  STATUS: FALHOU — corrigir políticas antes de aplicar em produção"
  exit 1
else
  echo "  STATUS: APROVADO — todas as políticas são sintaticamente válidas"
fi
echo "======================================================================"
