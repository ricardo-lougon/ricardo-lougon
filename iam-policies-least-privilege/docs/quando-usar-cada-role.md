# Guia de Decisão — Qual Role para Qual Função?

## Fluxograma de Decisão

```
A pessoa precisa...
│
├─ Auditar configurações de segurança e conformidade?
│  ├─ Precisa ver EC2, redes, e toda infra? → SecurityAuditor
│  └─ Foco em LGPD, Security Hub, Config, GuardDuty? → ComplianceAnalyst
│
├─ Trabalhar com dados (pipelines, ETL, analytics)?
│  └─ Os dados são pseudonimizados / não-PII direto? → DataEngineer
│     (Se precisar de dados pessoais identificáveis → escalar para DPO + revisão)
│
├─ Desenvolver e testar aplicações?
│  └─ Apenas em dev/staging, com boundary aplicado → CloudDeveloper
│
├─ Responder a um incidente ativo?
│  └─ Com ticket de incidente aberto → IncidentResponder (sessão 1h)
│
└─ Responsável pela proteção de dados / LGPD?
   └─ DPO da organização → DPOOfficer
```

---

## Tabela de Referência Rápida

| Quem é | Role correta | Ambiente | Duração da sessão |
|---|---|---|---|
| Analista de Compliance, GRC | `ComplianceAnalyst` | Todos | 8h |
| Auditor externo / interno | `SecurityAuditor` | Todos (read-only) | 4h |
| Desenvolvedor backend/cloud | `CloudDeveloper` | Dev/Staging apenas | 8h |
| DPO / Encarregado LGPD | `DPOOfficer` | Todos | 8h |
| Engenheiro de dados | `DataEngineer` | Dev/Staging/Prod (buckets analytics) | 8h |
| Resposta a incidente | `IncidentResponder` | Todos (break-glass) | **1h máximo** |

---

## Regras de Ouro

### 1. Nunca use uma role mais ampla quando uma menor atende

❌ **Errado:** Auditor usando `SecurityAuditor` quando só precisa verificar um Security Group  
✅ **Certo:** Usar `ComplianceAnalyst` para auditorias de conformidade LGPD

### 2. IncidentResponder é break-glass — não é role de uso diário

O uso da `IncidentResponder` **deve** ser acompanhado de:
- Ticket de incidente com ID documentado
- Notificação automática ao CISO e DPO (via CloudWatch Events)
- Revisão pós-incidente das ações tomadas no CloudTrail

### 3. CloudDeveloper nunca em produção

A role `CloudDeveloper` possui Deny explícito para buckets `*-prod*` e `*-production*`.
Para qualquer acesso em produção, o desenvolvedor deve solicitar aprovação ao líder técnico ou usar uma role específica de produção com aprovação documentada.

### 4. DataEngineer só em dados pseudonimizados

Se um engenheiro de dados precisar acessar CPFs, nomes ou e-mails em texto claro para alguma finalidade legítima:
1. O pedido deve ser aprovado pelo DPO
2. O acesso deve ser temporário e auditado
3. A justificativa de base legal deve ser documentada

### 5. Permission Boundary obrigatório para CloudDeveloper

A role `CloudDeveloper` **deve** ser criada com o `DeveloperPermissionBoundary` aplicado:
```bash
aws iam create-role \
  --role-name CloudDeveloperRole \
  --permissions-boundary arn:aws:iam::ACCOUNT_ID:policy/DeveloperPermissionBoundary \
  --assume-role-policy-document file://trust-policy.json
```

---

## Processo de Solicitação de Acesso

```
1. Colaborador identifica qual role precisa (usar tabela acima)
         ↓
2. Abre ticket no sistema de ITSM com justificativa de negócio
         ↓
3. Aprovação do gestor direto (obrigatória)
         ↓
4. Para roles com acesso a dados pessoais: aprovação adicional do DPO
         ↓
5. Time de segurança provisiona acesso com data de expiração
         ↓
6. Revisão trimestral de todos os acessos ativos
```

---

## Revisão Periódica de Permissões

| Frequência | O que revisar |
|---|---|
| **Mensal** | IncidentResponder — uso registrado no período |
| **Trimestral** | Todas as roles ativas: ainda necessárias? Base legal ainda válida? |
| **Semestral** | Políticas em si: permissões excessivas que nunca foram usadas (via IAM Access Advisor) |
| **Anual** | Revisão completa de toda a estrutura RBAC |

Para o processo detalhado de revisão, ver [como-revisar-permissoes.md](como-revisar-permissoes.md).
