# ✅ Checklist Res. BCB 4.893/2021 × AWS — Setor Financeiro

> Checklist específico para **instituições financeiras** reguladas pelo Banco Central do Brasil.  
> A Resolução BCB 4.893/2021 é mais restritiva que a LGPD em vários aspectos — use este checklist em adição ao `lgpd-completo.md`.

**Aplica-se a:** Bancos, fintechs, corretoras, seguradoras, pagamentos, cooperativas de crédito e demais IF reguladas pelo BCB.

**Data da auditoria:** ____/____/________  
**Responsável:** ___________________________  
**Score:** _____ / 20 controles conformes

---

**Legenda:** 🔴 Crítico · 🟡 Alto · 🟢 Médio

---

## BLOCO 1 — Política de Segurança Cibernética (Art. 2º)

| # | Controle | Base Legal | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|---|
| 01 | Política de Segurança Cibernética formalmente aprovada pela diretoria e publicada internamente | Art. 2º | Ata de aprovação pela diretoria + data de publicação | Documento aprovado, vigente, com revisão anual | ☐ | 🔴 |
| 02 | Política inclui procedimentos para classificação de informações por grau de sigilo | Art. 2º, §1º I | Verificar existência de taxonomia de dados na política | Classificação: público / interno / confidencial / restrito | ☐ | 🟡 |
| 03 | Política contempla mecanismos de autenticação | Art. 2º, §1º II | Seção de autenticação da política + implementação no IAM | MFA obrigatório + senhas fortes documentados na política | ☐ | 🔴 |
| 04 | Política descreve controles de criptografia para dados em trânsito e repouso | Art. 2º, §1º IV | Seção de criptografia + implementação verificada no AWS | TLS 1.2+ e SSE-KMS documentados e implementados | ☐ | 🔴 |

---

## BLOCO 2 — Controles de Acesso e Identidade (Art. 4º, I)

| # | Controle | Base Legal | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|---|
| 05 | Princípio do menor privilégio implementado em toda a organização | Art. 4º, I | IAM Access Analyzer sem findings · Credential Report revisado | Zero access excessivo detectado pelo Access Analyzer | ☐ | 🔴 |
| 06 | MFA obrigatório para TODOS os acessos a sistemas de informação (não apenas console AWS) | Art. 4º, I | IAM Credential Report + SCP de MFA aplicada | 100% de cobertura de MFA · SCP ativa | ☐ | 🔴 |
| 07 | Segregação de funções implementada: nenhum colaborador controla todo o ciclo de uma operação | Art. 4º, I | Matriz RACI + revisão de roles IAM | Nenhum usuário com roles incompatíveis acumuladas | ☐ | 🔴 |
| 08 | Revisão periódica de acessos (mínimo trimestral para acessos a dados de clientes) | Art. 4º, I | Evidência da última revisão trimestral documentada | Ata de revisão com data e responsável | ☐ | 🔴 |

---

## BLOCO 3 — Criptografia e Residência de Dados (Arts. 4º III e IV)

| # | Controle | Base Legal | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|---|
| 09 | Dados de clientes armazenados **exclusivamente** em território nacional (sa-east-1) | Art. 4º, III | SCP bloqueando regiões fora do Brasil + inventário Config | SCP ativa · Config: zero recursos em regiões não-BR | ☐ | 🔴 |
| 10 | Backups de dados de clientes também em sa-east-1 (não replicar automaticamente para outras regiões) | Art. 4º, III | RDS automated backups region + S3 Replication rules | Nenhuma regra de replicação cross-region para dados de clientes | ☐ | 🔴 |
| 11 | Criptografia de dados em repouso com chaves gerenciadas pelo cliente (CMK) | Art. 4º, IV | KMS → todas as CMKs ativas com rotação habilitada | CMKs para cada categoria de dado sensível + rotação anual | ☐ | 🔴 |
| 12 | Criptografia de dados em trânsito — TLS 1.2 mínimo em todos os canais | Art. 4º, IV | ALB security policy + RDS `force_ssl` + S3 `aws:SecureTransport` | TLS 1.2+ obrigatório · rejeição de versões anteriores testada | ☐ | 🔴 |

---

## BLOCO 4 — Testes e Varreduras (Art. 4º, VIII)

| # | Controle | Base Legal | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|---|
| 13 | Testes de vulnerabilidade realizados periodicamente (mínimo semestral) | Art. 4º, VIII | Relatórios de pentest ou vulnerability assessment | Relatório do último semestre com findings e remediações | ☐ | 🔴 |
| 14 | AWS Security Hub ativo com score ≥ 80% nos padrões de conformidade | Art. 4º, VIII | Security Hub → Summary → score por standard | Score documentado mensalmente · tendência de melhoria | ☐ | 🟡 |
| 15 | Amazon Inspector ativo para varredura de vulnerabilidades em EC2 e containers | Art. 4º, VIII | Inspector → Coverage · Findings por severidade | Zero findings críticos não tratados em mais de 30 dias | ☐ | 🟡 |

---

## BLOCO 5 — Resposta a Incidentes e Notificação ao BCB (Arts. 4º VIII e 7º)

| # | Controle | Base Legal | Como Verificar | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|---|
| 16 | Plano de resposta a incidentes cibernéticos documentado, testado e atualizado | Art. 4º, VIII | Evidência de simulação anual + data de última atualização | Simulação realizada em até 12 meses + runbook atualizado | ☐ | 🔴 |
| 17 | Registro de incidentes mantido por **mínimo 5 anos** | Art. 4º, VI | S3 lifecycle + Object Lock para logs de incidentes | Logs em S3 Glacier com retenção de 5 anos configurada | ☐ | 🔴 |
| 18 | Procedimento de notificação ao Banco Central em caso de incidente relevante | Art. 7º | Runbook com etapa de notificação ao BCB + responsável definido | Contato do BCB documentado · prazo de notificação mapeado | ☐ | 🔴 |

---

## BLOCO 6 — Continuidade de Negócios (Art. 4º, V)

| # | Controle | Base Legal | Como Verificar na AWS | Evidência Esperada | Status | Criticidade |
|---|---|---|---|---|---|---|
| 19 | Plano de continuidade de negócios (PCN) que inclua cenários de falha em cloud | Art. 4º, V | Documentação do PCN + último teste de recuperação | PCN testado em até 12 meses com RTO/RPO definidos | ☐ | 🟡 |
| 20 | RDS Multi-AZ ativo para bancos de dados críticos de clientes | Art. 4º, V | `aws rds describe-db-instances --query '*.MultiAZ'` | Todos os RDS com dados de clientes em Multi-AZ | ☐ | 🟡 |

---

## 📊 Sumário de Conformidade BCB 4.893

| Bloco | Controles | ☑ Conformes | ☒ Não-conformes | Score |
|---|---|---|---|---|
| 1 — Política de Segurança | 4 | ___ | ___ | ___% |
| 2 — Acesso e Identidade | 4 | ___ | ___ | ___% |
| 3 — Criptografia e Residência | 4 | ___ | ___ | ___% |
| 4 — Testes e Varreduras | 3 | ___ | ___ | ___% |
| 5 — Resposta a Incidentes | 3 | ___ | ___ | ___% |
| 6 — Continuidade de Negócios | 2 | ___ | ___ | ___% |
| **TOTAL** | **20** | **___** | **___** | **___%** |

---

> ⚠️ **Atenção:** Instituições financeiras sujeitas à BCB 4.893/2021 que descumprirem os controles acima estão expostas a sanções administrativas do Banco Central, além das sanções da ANPD pela LGPD. Os dois regimes se aplicam simultaneamente.

---

*Checklist complementar: [LGPD Completo](lgpd-completo.md) · [ISO 27001](iso27001-aws-mapping.md)*
