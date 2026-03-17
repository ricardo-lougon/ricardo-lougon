# ✅ Checklist LGPD × AWS — 26 Controles Auditáveis

> Use este checklist para auditar a conformidade da sua infraestrutura AWS com a LGPD e normas correlatas.  
> Cada controle possui: descrição, base legal, como verificar e criticidade.

**Legenda de criticidade:** 🔴 Alta | 🟡 Média-Alta | 🟢 Média

---

## 🔐 BLOCO 1 — Identidade e Controle de Acesso (IAM)

| # | Controle | Base Legal | Como Verificar | Status | Criticidade |
|---|---|---|---|---|---|
| 01 | Nenhum usuário com política AdministratorAccess em uso operacional | LGPD Art. 46 · BCB 4.893 Art. 4º I | IAM Console → Users → verificar políticas anexadas | ☐ | 🔴 |
| 02 | IAM Access Analyzer ativo sem findings de acesso excessivo | LGPD Art. 46 · ISO 27001 5.15 | Access Analyzer → Findings = zero ou tratados | ☐ | 🔴 |
| 03 | MFA ativo para 100% dos usuários IAM | LGPD Art. 46 · BCB 4.893 Art. 4º I | IAM → Credential Report → coluna `mfa_active` = true para todos | ☐ | 🔴 |
| 04 | MFA físico (hardware) na conta root | LGPD Art. 46 · BCB 4.893 Art. 4º I | Trusted Advisor → Security → MFA on root | ☐ | 🔴 |
| 05 | Zero access keys criadas para a conta root | LGPD Art. 46 | IAM → Security Status → No root access keys | ☐ | 🔴 |
| 06 | SCP ativa bloqueando regiões fora de sa-east-1 | LGPD Art. 33 · BCB 4.893 Art. 4º III | Organizations → Policies → verificar SCP de região | ☐ | 🔴 |
| 07 | Segregação de funções: nenhum usuário acumula Dev + Admin + Audit | LGPD Art. 46 · ISO 27001 5.3 | Revisão manual da matriz RACI vs permissões IAM | ☐ | 🟡 |
| 08 | Revisão de permissões IAM realizada nos últimos 90 dias | LGPD Art. 46 · ISO 27001 5.18 | Evidência documentada da última revisão | ☐ | 🟡 |

---

## 🌐 BLOCO 2 — Segurança de Rede (VPC)

| # | Controle | Base Legal | Como Verificar | Status | Criticidade |
|---|---|---|---|---|---|
| 09 | Arquitetura three-tier: dados pessoais em subnet privada (sem acesso direto à internet) | LGPD Art. 46 · NIST CSF PR.AC-5 | VPC Console → verificar que RDS/DynamoDB estão em subnets sem route para IGW | ☐ | 🔴 |
| 10 | Security Groups sem regras `0.0.0.0/0` para portas de banco de dados (3306, 5432, 1433, 27017) | LGPD Art. 46 | Config Rule: `restricted-ssh` e `restricted-common-ports` | ☐ | 🔴 |
| 11 | VPC Flow Logs ativos em todas as VPCs | LGPD Art. 48 · BCB 4.893 Art. 4º VI | EC2 → VPC → cada VPC → Flow Logs tab | ☐ | 🟡 |
| 12 | VPC Endpoints (PrivateLink) para S3 e KMS | LGPD Art. 33 | VPC → Endpoints → verificar gateways para s3 e kms em sa-east-1 | ☐ | 🟡 |
| 13 | NACLs configuradas como camada adicional de defesa nas subnets de dados | NIST CSF PR.AC-5 | VPC → Network ACLs → regras da subnet de dados | ☐ | 🟢 |

---

## 🔒 BLOCO 3 — Criptografia e Proteção de Dados

| # | Controle | Base Legal | Como Verificar | Status | Criticidade |
|---|---|---|---|---|---|
| 14 | Todos os buckets S3 com criptografia SSE-KMS ativa (não SSE-S3) | LGPD Art. 46 · BCB 4.893 Art. 4º IV | Config Rule: `s3-default-encryption-kms` = COMPLIANT | ☐ | 🔴 |
| 15 | Todos os volumes RDS com criptografia ativa | LGPD Art. 46 · PCI DSS Req. 3.4 | Config Rule: `rds-storage-encrypted` = COMPLIANT | ☐ | 🔴 |
| 16 | Criptografia EBS habilitada por padrão na conta | LGPD Art. 46 | EC2 → Account Attributes → EBS encryption = Enabled | ☐ | 🔴 |
| 17 | Política S3 bloqueando acesso HTTP (apenas HTTPS) | BCB 4.893 Art. 4º IV · ISO 27001 8.24 | S3 → bucket policy → verificar `aws:SecureTransport: false` com Deny | ☐ | 🔴 |
| 18 | ALB configurado com política TLS 1.2+ | BCB 4.893 Art. 4º IV | EC2 → Load Balancers → Listeners → Security Policy | ☐ | 🔴 |
| 19 | CMKs com rotação anual automática habilitada | ISO 27001 8.24 | KMS → Customer managed keys → Key rotation = Enabled | ☐ | 🟡 |
| 20 | Credenciais de banco de dados gerenciadas pelo Secrets Manager com rotação automática | LGPD Art. 46 · ISO 27001 8.24 | Secrets Manager → verificar rotation schedule | ☐ | 🟡 |

---

## 📋 BLOCO 4 — Logs, Rastreabilidade e Conformidade Contínua

| # | Controle | Base Legal | Como Verificar | Status | Criticidade |
|---|---|---|---|---|---|
| 21 | CloudTrail ativo em todas as regiões com validação de integridade | LGPD Art. 37 · Marco Civil Art. 13 | Config Rule: `cloud-trail-enabled` + `cloudtrail-log-file-validation-enabled` | ☐ | 🔴 |
| 22 | Bucket de logs com retenção mínima de 5 anos e sem permissão de delete | BCB 4.893 Art. 4º VI | S3 → lifecycle rules + bucket policy com Deny DeleteObject | ☐ | 🔴 |
| 23 | AWS Config Recorder ativo cobrindo todos os recursos | LGPD Art. 37 · ISO 27001 8.15 | Config → Settings → Recording is on | ☐ | 🔴 |
| 24 | AWS Security Hub ativo com CIS Benchmark — score ≥ 80% | BCB 4.893 Art. 4º VIII · NIST CSF | Security Hub → Summary → score dos standards ativos | ☐ | 🟡 |
| 25 | Amazon GuardDuty ativo com alertas configurados para findings de severidade ≥7.0 | LGPD Art. 48 · BCB 4.893 Art. 4º VIII | GuardDuty → Settings → SNS notifications | ☐ | 🔴 |
| 26 | Plano de resposta a incidentes documentado, testado e com contato do DPO | LGPD Art. 48 · BCB 4.893 Art. 4º VIII | Evidência do último exercício/simulação + contato DPO atualizado | ☐ | 🔴 |

---

## 📊 Sumário de Conformidade

| Bloco | Total | ✅ Compliant | ❌ Non-Compliant | % |
|---|---|---|---|---|
| IAM | 8 | ___ | ___ | ___ |
| VPC | 5 | ___ | ___ | ___ |
| Criptografia | 7 | ___ | ___ | ___ |
| Logs / Conformidade | 6 | ___ | ___ | ___ |
| **TOTAL** | **26** | **___** | **___** | **___%** |

---

## 🔴 Controles Críticos — Não-conformidade configura infração direta à LGPD

Se qualquer um dos controles abaixo estiver não-conforme, a organização está em **risco regulatório imediato**:

- `03` MFA em todos os usuários
- `06` SCP bloqueando regiões estrangeiras
- `09` Dados pessoais em subnets privadas
- `14` Criptografia S3 com KMS
- `15` Criptografia RDS
- `21` CloudTrail ativo
- `25` GuardDuty ativo
- `26` Plano de resposta a incidentes

---

## 📝 Histórico de Auditorias

| Data | Responsável | Score | Observações |
|---|---|---|---|
| ____/____/____ | _______________ | ___/26 | |
| ____/____/____ | _______________ | ___/26 | |
| ____/____/____ | _______________ | ___/26 | |

---

*Playbook completo: [aws-security-playbook-lgpd](../README.md)*  
*Autor: Ricardo Neves Lougon — Bacharel em Direito · Especialista AWS Security*
