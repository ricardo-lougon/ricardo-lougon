# 🔑 IAM Policies — Menor Privilégio para Ambientes AWS com LGPD

> Biblioteca de políticas IAM, SCPs e Permission Boundaries prontas para uso, construídas sobre o princípio do **menor privilégio** e mapeadas às obrigações da LGPD e normas brasileiras.

---

## ⚖️ Base Legal

O princípio do menor privilégio não é apenas boa prática de segurança — é **obrigação legal** no Brasil:

| Norma | Dispositivo | Exigência |
|---|---|---|
| LGPD | Art. 46 | Medidas técnicas para proteger dados de acessos não autorizados |
| Res. BCB 4.893/2021 | Art. 4º, I | Controles de acesso baseados no menor privilégio |
| ISO 27001:2022 | Controle 5.15 | Gerenciamento de identidade e acesso |
| ISO 27001:2022 | Controle 5.18 | Direitos de acesso — concessão, revisão e revogação |
| NIST CSF 2.0 | PR.AC-4 | Permissões gerenciadas incorporando os conceitos de menor privilégio |

---

## 📁 Estrutura do Repositório

```
iam-policies-least-privilege/
│
├── README.md
│
├── policies/
│   ├── roles/                          # Políticas por função (RBAC)
│   │   ├── compliance-analyst.json     # Analista de Compliance Cloud
│   │   ├── security-auditor.json       # Auditor de Segurança (read-only)
│   │   ├── cloud-developer.json        # Desenvolvedor Cloud (sem IAM, sem billing)
│   │   ├── dpo-officer.json            # DPO — acesso aos relatórios de dados pessoais
│   │   ├── incident-responder.json     # Resposta a incidentes (break-glass, sessão 1h)
│   │   └── data-engineer.json          # Engenheiro de dados (S3/Glue/Athena, sem PII direto)
│   │
│   ├── scps/                           # Service Control Policies (AWS Organizations)
│   │   ├── scp-require-mfa.json        # Exigir MFA em toda a organização
│   │   ├── scp-deny-regions.json       # Bloquear regiões fora de sa-east-1
│   │   ├── scp-protect-logs.json       # Proteger logs de auditoria contra deleção
│   │   ├── scp-deny-root-actions.json  # Bloquear ações críticas da conta root
│   │   └── scp-enforce-encryption.json # Exigir criptografia em recursos criados
│   │
│   └── boundaries/
│       └── developer-permission-boundary.json  # Limitar escopo máximo de devs
│
├── docs/
│   ├── quando-usar-cada-role.md        # Guia de decisão: qual role para qual função
│   ├── como-revisar-permissoes.md      # Processo de revisão periódica de permissões
│   └── matriz-raci.md                 # Matriz de responsabilidades
│
├── scripts/
│   ├── audit-unused-permissions.sh    # Detectar permissões nunca usadas (via CloudTrail)
│   └── rotate-access-keys.sh          # Rotacionar access keys com mais de 90 dias
│
└── tests/
    └── policy-validation.sh           # Validar sintaxe de todas as políticas
```

---

## 🚀 Como Usar

### Passo 1 — Escolher a role correta
Consulte [quando-usar-cada-role.md](docs/quando-usar-cada-role.md) para identificar qual política se aplica a cada função da sua equipe.

### Passo 2 — Criar a política no AWS IAM
```bash
# Criar política a partir do arquivo JSON
aws iam create-policy \
  --policy-name "ComplianceAnalystPolicy" \
  --policy-document file://policies/roles/compliance-analyst.json \
  --description "Acesso read-only a serviços de segurança e compliance — LGPD Art. 46"
```

### Passo 3 — Criar a role e anexar a política
```bash
# Criar a role (com trust policy para usuários da conta)
aws iam create-role \
  --role-name "ComplianceAnalystRole" \
  --assume-role-policy-document file://trust-policy-users.json

# Anexar a política à role
aws iam attach-role-policy \
  --role-name "ComplianceAnalystRole" \
  --policy-arn "arn:aws:iam::ACCOUNT_ID:policy/ComplianceAnalystPolicy"
```

### Passo 4 — Aplicar SCPs via AWS Organizations
```bash
# Criar SCP
aws organizations create-policy \
  --name "RequireMFA" \
  --type SERVICE_CONTROL_POLICY \
  --description "Exigir MFA — LGPD Art. 46 + BCB 4.893 Art. 4º I" \
  --content file://policies/scps/scp-require-mfa.json

# Aplicar à OU de produção
aws organizations attach-policy \
  --policy-id p-xxxxxxxxxx \
  --target-id ou-xxxx-xxxxxxxx
```

---

## ⚠️ Princípios de Design

Todas as políticas neste repositório seguem estes princípios:

1. **Deny explícito para ações destrutivas** — deleção de logs, desativação de CloudTrail e remoção de MFA são sempre negados, mesmo que uma política mais ampla os permita.

2. **Sem wildcards em recursos sensíveis** — `"Resource": "*"` é usado apenas onde tecnicamente necessário. Recursos de dados pessoais usam ARNs específicos.

3. **Condições sempre que possível** — MFA, região, tag de recurso e horário de acesso são usados como condições para reduzir a superfície de ataque.

4. **Separação entre administração e uso de chaves KMS** — quem administra CMKs não pode usá-las para decrypt, e vice-versa.

5. **Revisão trimestral obrigatória** — ver [como-revisar-permissoes.md](docs/como-revisar-permissoes.md).

---

## 🗺️ Mapa de Roles × Serviços AWS

| Role | IAM | S3 | EC2 | RDS | CloudTrail | Security Hub | KMS | Billing |
|---|---|---|---|---|---|---|---|---|
| ComplianceAnalyst | 📖 | 📖¹ | ❌ | ❌ | 📖 | 📖 | ❌ | ❌ |
| SecurityAuditor | 📖 | 📖¹ | 📖 | 📖 | 📖 | 📖 | 📖 | ❌ |
| CloudDeveloper | ❌ | ✏️² | ✏️² | ✏️² | ❌ | ❌ | ❌ | ❌ |
| DPOOfficer | ❌ | 📖³ | ❌ | ❌ | 📖 | 📖 | ❌ | ❌ |
| IncidentResponder | ✏️⁴ | 📖 | ✏️⁴ | 📖 | 📖 | 📖 | ❌ | ❌ |
| DataEngineer | ❌ | ✏️⁵ | ❌ | 📖 | ❌ | ❌ | ❌ | ❌ |

**Legenda:** 📖 Read-only · ✏️ Read/Write · ❌ Sem acesso  
¹ Apenas metadados de bucket, sem acesso a objetos · ² Apenas em contas de dev/staging  
³ Apenas relatórios Macie e logs de acesso · ⁴ Sessão temporária de 1h (break-glass)  
⁵ Apenas buckets sem dados pessoais diretos (pseudonimizados)

---

## 👤 Autor

**Ricardo Neves Lougon**  
Bacharel em Direito · Especialista AWS Security · Compliance Cloud  
[![LinkedIn](https://img.shields.io/badge/LinkedIn-ricardolougon-0A66C2?style=flat&logo=linkedin)](https://www.linkedin.com/in/ricardo-lougon-738426287/)
[![Playbook](https://img.shields.io/badge/Ver%20também-AWS%20Security%20Playbook%20LGPD-2E4057?style=flat)](https://github.com/ricardo-lougon/AWS-Certified-Cloud-Practitioner/blob/main/aws-security-playbook-lgpd/README.md)

---

*Keywords: AWS IAM · Least Privilege · LGPD · SCP · RBAC · Permission Boundary · Zero Trust · GRC · Compliance · BCB 4.893*
