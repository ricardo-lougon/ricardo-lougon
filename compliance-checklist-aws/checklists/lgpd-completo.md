# ✅ Checklist LGPD × AWS — 30 Controles Auditáveis

> **Instrumento de auditoria** para verificar conformidade de ambientes AWS com a Lei Geral de Proteção de Dados (Lei 13.709/2018).  
> Cada controle possui: base legal, como verificar, evidência esperada e criticidade.

**Data da auditoria:** ____/____/________  
**Responsável:** ___________________________  
**Aprovado por (DPO):** ___________________________  
**Score:** _____ / 30 controles conformes

---

**Legenda:** 🔴 Crítico (infração direta se não-conforme) · 🟡 Alto · 🟢 Médio  
**Status:** ☐ Não verificado · ☑ Conforme · ☒ Não-conforme · ➖ Não aplicável

---

## BLOCO A — Princípios do Tratamento de Dados (Arts. 6º e 7º)

### A1 — Finalidade e Base Legal do Tratamento
**Dispositivo:** Art. 7º — O tratamento de dados pessoais só é permitido mediante base legal

| # | Controle | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 01 | Inventário de dados pessoais mapeado (quais dados, onde estão na AWS, qual finalidade) | Amazon Macie → classificação de buckets S3 + documentação de mapeamento de dados | Relatório Macie sem dados pessoais em locais não inventariados | ☐ | 🔴 |
| 02 | Base legal documentada para cada categoria de dado tratado | Documento de registro de tratamento (Art. 37) + tags nos recursos AWS com `DataPurpose` | Registro de atividades de tratamento atualizado | ☐ | 🔴 |
| 03 | Dados pessoais de crianças tratados com consentimento dos responsáveis | Documentação do processo + evidência de coleta de consentimento | Fluxo de coleta de consentimento documentado e auditável | ☐ | 🔴 |

---

## BLOCO B — Segurança Técnica (Art. 46)

**Dispositivo:** Art. 46 — Agentes de tratamento devem adotar medidas de segurança, técnicas e administrativas aptas a proteger os dados pessoais

| # | Controle | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 04 | Criptografia em repouso ativa em todos os serviços com dados pessoais (S3, RDS, EBS, DynamoDB) | `aws configservice get-compliance-details-by-config-rule --config-rule-name s3-default-encryption-kms` + RDS `rds-storage-encrypted` | Config Rules = COMPLIANT para todos os recursos | ☐ | 🔴 |
| 05 | Criptografia em trânsito (TLS 1.2+) em todas as APIs e conexões de banco | ALB listener policy + `aws rds describe-db-instances --query '*.PendingModifiedValues'` | ALB com `ELBSecurityPolicy-TLS13-1-2-2021-06` ou superior | ☐ | 🔴 |
| 06 | Controle de acesso baseado no menor privilégio (nenhum usuário com permissão além do necessário) | IAM Access Analyzer → zero findings ativos | Relatório Access Analyzer sem findings de acesso excessivo | ☐ | 🔴 |
| 07 | MFA obrigatório para todos os acessos administrativos | IAM → Credential Report → coluna `mfa_active` | 100% dos usuários com MFA ativo | ☐ | 🔴 |
| 08 | Dados pessoais em sub-redes privadas (sem exposição direta à internet) | VPC → verificar que RDS/DynamoDB não têm rota para Internet Gateway | Arquitetura three-tier documentada | ☐ | 🔴 |
| 09 | Varredura automatizada de configurações incorretas | AWS Security Hub ativo + score ≥ 80% no CIS Benchmark | Relatório Security Hub do período | ☐ | 🟡 |
| 10 | Amazon Macie ativo detectando dados pessoais expostos | Macie → zero findings de dados sensíveis em buckets públicos ou não criptografados | Relatório Macie mensal sem findings críticos | ☐ | 🟡 |

---

## BLOCO C — Registro de Operações de Tratamento (Art. 37)

**Dispositivo:** Art. 37 — O controlador e o operador devem manter registro das operações de tratamento de dados pessoais

| # | Controle | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 11 | AWS CloudTrail ativo em todas as regiões registrando acesso a dados pessoais | `aws cloudtrail describe-trails --include-shadow-trails false` → `IsMultiRegionTrail: true` | Trail multi-region com validação de integridade ativa | ☐ | 🔴 |
| 12 | S3 Access Logging habilitado em buckets com dados pessoais | `aws s3api get-bucket-logging --bucket NOME_DO_BUCKET` | Logs de acesso ao bucket ativados e retidos | ☐ | 🟡 |
| 13 | RDS logs de auditoria habilitados (general log + audit log) | RDS → Parameter Group → `general_log = 1` ou `audit_log_connection` | Logs de query habilitados nos bancos com dados pessoais | ☐ | 🟡 |
| 14 | Logs retidos pelo prazo legal mínimo (1 ano online + 5 anos em arquivo para BCB) | S3 Lifecycle Rules nos buckets de logs | Lifecycle configurado: Standard → Glacier após 1 ano, expiração após 5 anos | ☐ | 🔴 |
| 15 | Logs protegidos contra deleção (nenhum operacional pode deletar logs de auditoria) | S3 bucket policy com `Deny s3:DeleteObject` para logs + Object Lock | Política de bucket com proteção de deleção ativa | ☐ | 🔴 |

---

## BLOCO D — Direitos dos Titulares (Arts. 17 a 22)

**Dispositivos:** Arts. 17-22 — Direitos de acesso, correção, exclusão, portabilidade e revogação

| # | Controle | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 16 | Processo documentado para atender requisições de titulares (acesso, correção, exclusão) | Documentação do processo + SLA definido (máximo 15 dias úteis recomendado) | Procedimento escrito + responsável designado | ☐ | 🔴 |
| 17 | Capacidade técnica de localizar todos os dados de um titular específico na AWS | Macie custom data identifier + mecanismo de busca por CPF/ID do titular | Demonstração funcional de busca de dados por titular | ☐ | 🟡 |
| 18 | Capacidade técnica de excluir/anonimizar dados de um titular (direito ao esquecimento) | Procedimento de deleção documentado + teste de execução | Script ou runbook de exclusão de dados por titular testado | ☐ | 🟡 |
| 19 | Portabilidade: dados exportáveis em formato estruturado e interoperável | Formato de exportação definido (JSON/CSV) + processo documentado | Mecanismo de exportação de dados pessoais por titular funcional | ☐ | 🟢 |

---

## BLOCO E — Transferência Internacional de Dados (Art. 33)

**Dispositivo:** Art. 33 — Transferência internacional permitida apenas com garantias adequadas

| # | Controle | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 20 | Dados pessoais armazenados exclusivamente em sa-east-1 (São Paulo) | SCP ativa bloqueando regiões fora do Brasil + inventário AWS Config | SCP documentada + Config mostrando zero recursos em outras regiões | ☐ | 🔴 |
| 21 | VPC Endpoints configurados para S3 e KMS (dados não trafegam pela internet pública) | `aws ec2 describe-vpc-endpoints --filters Name=service-name,Values=*s3*` | Endpoint Gateway para S3 e Interface Endpoint para KMS ativos | ☐ | 🟡 |
| 22 | Cláusulas contratuais de proteção de dados com fornecedores AWS (DPA assinado) | AWS Data Processing Addendum disponível no AWS Artifact | DPA baixado e assinado — disponível em AWS Artifact | ☐ | 🔴 |
| 23 | Contratos com operadores terceiros incluem cláusulas LGPD (Art. 39) | Revisão jurídica dos contratos com fornecedores de cloud e SaaS | Contratos com cláusulas de conformidade LGPD revisados pelo jurídico | ☐ | 🟡 |

---

## BLOCO F — Encarregado de Proteção de Dados / DPO (Art. 41)

**Dispositivo:** Art. 41 — O controlador deverá indicar encarregado pelo tratamento de dados pessoais

| # | Controle | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 24 | DPO formalmente designado e publicado no site/canal de comunicação da organização | Verificar publicação pública do nome/contato do DPO | Nome e contato do DPO publicados acessível aos titulares | ☐ | 🔴 |
| 25 | DPO possui acesso adequado às ferramentas de conformidade AWS (role DPOOfficer) | IAM → verificar existência e atribuição da role DPOOfficer | Role com permissões adequadas atribuída ao DPO | ☐ | 🟡 |

---

## BLOCO G — Resposta a Incidentes e Notificação (Art. 48)

**Dispositivo:** Art. 48 — Comunicar à ANPD e ao titular incidentes que possam acarretar risco ou dano relevante

| # | Controle | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 26 | Plano de resposta a incidentes documentado e testado (simulação ≥ 1x/ano) | Evidência do último exercício de simulação | Data e resultado do último tabletop exercise documentados | ☐ | 🔴 |
| 27 | Prazo de 72h para notificação à ANPD mapeado no runbook de incidentes | Runbook com checklist de notificação e responsáveis identificados | Runbook com etapa de notificação ANPD em ≤72h | ☐ | 🔴 |
| 28 | GuardDuty ativo com alertas para eventos que podem indicar vazamento | GuardDuty → Findings de severidade ≥7.0 com SNS configurado | Alerta SNS funcional para findings críticos do GuardDuty | ☐ | 🔴 |
| 29 | Canal de comunicação com titulares em caso de incidente definido | Processo documentado: e-mail, notificação in-app, carta, etc. | Modelo de comunicação ao titular em caso de incidente | ☐ | 🟡 |

---

## BLOCO H — Governança e Responsabilização (Arts. 50 e 52)

**Dispositivos:** Art. 50 — Boas práticas; Art. 52 — Sanções administrativas

| # | Controle | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|
| 30 | Programa de governança de privacidade documentado (política, treinamentos, revisões periódicas) | Existência de política de privacidade interna + registro de treinamentos realizados | Política de privacidade interna + ata de treinamento de colaboradores | ☐ | 🟡 |

---

## 📊 Sumário de Conformidade

| Bloco | Controles | ☑ Conformes | ☒ Não-conformes | ➖ N/A | Score |
|---|---|---|---|---|---|
| A — Princípios e Base Legal | 3 | ___ | ___ | ___ | ___% |
| B — Segurança Técnica | 7 | ___ | ___ | ___ | ___% |
| C — Registro de Operações | 5 | ___ | ___ | ___ | ___% |
| D — Direitos dos Titulares | 4 | ___ | ___ | ___ | ___% |
| E — Transferência Internacional | 4 | ___ | ___ | ___ | ___% |
| F — DPO | 2 | ___ | ___ | ___ | ___% |
| G — Resposta a Incidentes | 4 | ___ | ___ | ___ | ___% |
| H — Governança | 1 | ___ | ___ | ___ | ___% |
| **TOTAL** | **30** | **___** | **___** | **___** | **___%** |

---

## 🔴 Controles Críticos — Prioridade de Remediação

Se não-conformes, estes controles representam **infração direta e autuável pela ANPD:**

`01` Inventário de dados · `02` Base legal documentada · `04` Criptografia em repouso · `06` Menor privilégio · `07` MFA · `08` Dados em subnet privada · `11` CloudTrail ativo · `14` Retenção de logs · `15` Proteção de logs · `16` Atendimento a titulares · `20` Residência em sa-east-1 · `22` DPA com AWS · `24` DPO designado · `26` Plano de incidentes · `27` Prazo 72h ANPD · `28` GuardDuty ativo

---

## 📝 Plano de Remediação

Para cada controle não-conforme, preencher:

| Controle # | Gap identificado | Ação corretiva | Responsável | Prazo | Custo estimado |
|---|---|---|---|---|---|
| | | | | | |
| | | | | | |
| | | | | | |

---

*Checklists complementares: [BCB 4.893](bcb-4893-financeiro.md) · [ISO 27001](iso27001-aws-mapping.md) · [CIS Benchmark](cis-benchmark-aws.md)*  
*Autor: Ricardo Neves Lougon — Bacharel em Direito · Especialista AWS Security*
