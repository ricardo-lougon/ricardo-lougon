#!/bin/bash
# =============================================================================
# rotate-access-keys.sh
# Identifica e rotaciona access keys com mais de 90 dias
# Modo --dry-run: apenas lista, sem executar rotação
#
# Base legal: ISO 27001:2022 Controle 8.24 | LGPD Art. 46
# Autor: Ricardo Neves Lougon — github.com/ricardolougon
# =============================================================================

set -euo pipefail

MAX_KEY_AGE_DAYS=90
DRY_RUN=false
SPECIFIC_USER=""

# Processar argumentos
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)   DRY_RUN=true; shift ;;
    --user)      SPECIFIC_USER="$2"; shift 2 ;;
    --max-days)  MAX_KEY_AGE_DAYS="$2"; shift 2 ;;
    *) echo "Uso: $0 [--dry-run] [--user USERNAME] [--max-days N]"; exit 1 ;;
  esac
done

echo "======================================================================"
echo "  Rotação de Access Keys — $(date '+%d/%m/%Y %H:%M')"
echo "  Limite: $MAX_KEY_AGE_DAYS dias | Dry run: $DRY_RUN"
echo "======================================================================"
echo ""

TODAY=$(date +%s)
ROTATED=0
SKIPPED=0

rotate_key() {
  local USERNAME="$1"
  local OLD_KEY_ID="$2"

  if [ "$DRY_RUN" = true ]; then
    echo "  [DRY-RUN] Rotacionaria key $OLD_KEY_ID do usuário $USERNAME"
    return
  fi

  echo "  Rotacionando key de $USERNAME..."

  # Criar nova access key
  NEW_KEY=$(aws iam create-access-key \
    --user-name "$USERNAME" \
    --query 'AccessKey.[AccessKeyId,SecretAccessKey]' \
    --output json)

  NEW_KEY_ID=$(echo "$NEW_KEY" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d[0])")

  # Desativar a key antiga (não deletar ainda — aguardar 7 dias)
  aws iam update-access-key \
    --user-name "$USERNAME" \
    --access-key-id "$OLD_KEY_ID" \
    --status Inactive

  echo "  ✓ Nova key criada: $NEW_KEY_ID"
  echo "  ✓ Key antiga desativada: $OLD_KEY_ID (deletar em 7 dias)"
  echo ""
  echo "  [AÇÃO NECESSÁRIA] Compartilhar nova key com $USERNAME de forma segura"
  echo "  [AÇÃO NECESSÁRIA] Deletar key antiga em 7 dias após confirmação de uso:"
  echo "    aws iam delete-access-key --user-name $USERNAME --access-key-id $OLD_KEY_ID"
  echo ""

  ROTATED=$((ROTATED + 1))
}

# Obter lista de usuários
if [ -n "$SPECIFIC_USER" ]; then
  USERS=("$SPECIFIC_USER")
else
  mapfile -t USERS < <(aws iam list-users --query 'Users[].UserName' --output text | tr '\t' '\n')
fi

echo "Verificando ${#USERS[@]} usuário(s)..."
echo ""

for USERNAME in "${USERS[@]}"; do
  # Obter access keys do usuário
  KEYS=$(aws iam list-access-keys \
    --user-name "$USERNAME" \
    --query 'AccessKeyMetadata[?Status==`Active`].[AccessKeyId,CreateDate]' \
    --output text 2>/dev/null)

  if [ -z "$KEYS" ]; then
    continue
  fi

  while IFS=$'\t' read -r KEY_ID CREATE_DATE; do
    [ -z "$KEY_ID" ] && continue

    # Calcular idade da key
    CREATE_EPOCH=$(date -d "$CREATE_DATE" +%s 2>/dev/null || \
                   date -j -f "%Y-%m-%dT%H:%M:%S+00:00" "$CREATE_DATE" +%s 2>/dev/null || \
                   echo "0")
    
    if [ "$CREATE_EPOCH" -eq 0 ]; then
      echo "  [AVISO] Não foi possível calcular idade da key $KEY_ID de $USERNAME"
      continue
    fi

    AGE_DAYS=$(( (TODAY - CREATE_EPOCH) / 86400 ))

    if [ "$AGE_DAYS" -gt "$MAX_KEY_AGE_DAYS" ]; then
      echo "  [ROTAÇÃO NECESSÁRIA] $USERNAME — key $KEY_ID com $AGE_DAYS dias (limite: $MAX_KEY_AGE_DAYS)"
      rotate_key "$USERNAME" "$KEY_ID"
    else
      echo "  [OK] $USERNAME — key $KEY_ID com $AGE_DAYS dias"
      SKIPPED=$((SKIPPED + 1))
    fi
  done <<< "$KEYS"
done

echo ""
echo "======================================================================"
echo "  Resumo:"
echo "  Keys rotacionadas: $ROTATED"
echo "  Keys dentro do prazo: $SKIPPED"
if [ "$DRY_RUN" = true ]; then
  echo ""
  echo "  Modo dry-run ativo — nenhuma alteração foi feita."
  echo "  Para executar: $0 (sem --dry-run)"
fi
echo "======================================================================"
