# Como Revisar Permissões IAM Periodicamente

> Revisão periódica de permissões é **obrigação legal** (ISO 27001:2022 Controle 5.18) e boa prática de segurança.  
> Este guia descreve o processo completo — do que verificar até como documentar para auditoria.

---

## Por Que Revisar?

- Colaboradores mudam de função mas mantêm permissões antigas (acúmulo)
- Permissões concedidas para projetos específicos não são removidas ao fim do projeto
- A ANPD pode solicitar evidência de que apenas pessoas autorizadas acessavam dados pessoais
- O IAM Access Analyzer frequentemente revela acessos excessivos que ninguém notou

---

## Calendário de Revisão

| Tipo de revisão | Frequência | Responsável | Evidência a guardar |
|---|---|---|---|
| Credenciais não usadas há 90+ dias | Mensal | Security Team | Relatório com ações tomadas |
| Access Keys com 90+ dias sem rotação | Mensal | Security Team | Relatório de rotação |
| Usuários sem MFA | Semanal (automatizado) | AWS Config | Alert CloudWatch |
| Permissões de cada role | Trimestral | Security Team + DPO | Ata de revisão |
| Estrutura completa RBAC | Semestral | CISO + DPO | Relatório formal |

---

## Revisão Mensal — Credenciais e Access Keys

### Passo 1 — Gerar o Credential Report
```bash
# Solicitar geração do relatório (pode levar alguns segundos)
aws iam generate-credential-report

# Aguardar e baixar
aws iam get-credential-report \
  --query 'Content' \
  --output text | base64 -d > credential-report-$(date +%Y%m).csv
```

### Passo 2 — Identificar usuários inativos
```bash
# Usuários que não fazem login há mais de 90 dias
awk -F',' 'NR>1 && $5 != "N/A" {
  cmd = "date -d " $5 " +%s"; cmd | getline last_used; close(cmd)
  now = systime()
  days = (now - last_used) / 86400
  if (days > 90) print $1, "— último login:", $5, "(", int(days), "dias atrás)"
}' credential-report-$(date +%Y%m).csv
```

### Passo 3 — Verificar access keys antigas
```bash
# Listar todas as access keys com data de criação
aws iam generate-credential-report && sleep 5
aws iam get-credential-report --query 'Content' --output text | \
  base64 -d | \
  awk -F',' 'NR>1 {print $1, $9, $10, $14, $15}' | \
  column -t
```

### Ações obrigatórias:
- Usuário sem login há **+90 dias** → desabilitar (não deletar ainda — aguardar 30 dias)
- Usuário sem login há **+120 dias** → deletar ou confirmar se ainda é necessário
- Access key sem uso há **+90 dias** → rotacionar ou deletar
- Access key com **+180 dias** de existência → rotacionar obrigatoriamente

---

## Revisão Trimestral — Permissões por Role

### Passo 1 — Gerar relatório de uso de permissões (IAM Access Advisor)
```bash
# Para cada role, gerar relatório de last accessed
for role in ComplianceAnalystRole SecurityAuditorRole CloudDeveloperRole DPOOfficerRole DataEngineerRole; do
  echo "=== $role ==="
  JOB_ID=$(aws iam generate-service-last-accessed-details \
    --arn "arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):role/$role" \
    --query 'JobId' --output text)
  
  sleep 5
  
  aws iam get-service-last-accessed-details \
    --job-id $JOB_ID \
    --query 'ServicesLastAccessed[?TotalAuthenticatedEntities>`0`].[ServiceName,LastAuthenticated]' \
    --output table
done
```

### Passo 2 — Perguntas de revisão por role

Para cada role, responda:

```
□ Alguma permissão não foi usada nos últimos 90 dias?
  → Se sim: avaliar remoção (documentar se mantida com justificativa)

□ Algum colaborador nesta role mudou de função?
  → Se sim: revisar se ainda necessita desta role

□ A base legal que justifica o acesso a dados pessoais ainda é válida?
  → Se não: revogar imediatamente

□ Houve findings do IAM Access Analyzer apontando acesso excessivo?
  → Se sim: corrigir antes de encerrar a revisão

□ A role possui Permission Boundary aplicada? (para CloudDeveloper)
  → Se não: aplicar imediatamente
```

### Passo 3 — Documentar a revisão

Salvar o seguinte template preenchido para fins de auditoria:

```
REVISÃO DE PERMISSÕES IAM — [MÊS/ANO]

Data da revisão: ____/____/________
Responsável: ___________________________
Aprovado por (DPO): ___________________________

ROLES REVISADAS:
  □ ComplianceAnalyst    — OK / Ajustes: _______________
  □ SecurityAuditor      — OK / Ajustes: _______________
  □ CloudDeveloper       — OK / Ajustes: _______________
  □ DPOOfficer           — OK / Ajustes: _______________
  □ IncidentResponder    — OK / Ajustes: _______________
  □ DataEngineer         — OK / Ajustes: _______________

AÇÕES TOMADAS:
  ___________________________________________________
  ___________________________________________________

PRÓXIMA REVISÃO AGENDADA: ____/____/________
```

---

## Revisão Automatizada — AWS Config Rules

Configure estas regras para detecção contínua (não substituem a revisão humana):

```bash
# MFA obrigatório para todos os usuários
aws configservice put-config-rule \
  --config-rule '{"ConfigRuleName":"iam-user-mfa-enabled","Source":{"Owner":"AWS","SourceIdentifier":"IAM_USER_MFA_ENABLED"}}'

# Sem políticas inline (usar apenas políticas gerenciadas)
aws configservice put-config-rule \
  --config-rule '{"ConfigRuleName":"iam-no-inline-policy-check","Source":{"Owner":"AWS","SourceIdentifier":"IAM_NO_INLINE_POLICY_CHECK"}}'

# Access keys com mais de 90 dias
aws configservice put-config-rule \
  --config-rule '{"ConfigRuleName":"access-keys-rotated","Source":{"Owner":"AWS","SourceIdentifier":"ACCESS_KEYS_ROTATED"},"InputParameters":"{\"maxAccessKeyAge\":\"90\"}"}'

# Usuários sem login há mais de 90 dias
aws configservice put-config-rule \
  --config-rule '{"ConfigRuleName":"iam-user-unused-credentials-check","Source":{"Owner":"AWS","SourceIdentifier":"IAM_USER_UNUSED_CREDENTIALS_CHECK"},"InputParameters":"{\"maxCredentialUsageAge\":\"90\"}"}'
```

---

## Referências

- [LGPD — Art. 46 (medidas de segurança)](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [ISO 27001:2022 — Controle 5.18 (revisão de direitos de acesso)](https://www.iso.org/standard/82875.html)
- [AWS IAM Access Advisor](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_access-advisor.html)
- [AWS IAM Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
