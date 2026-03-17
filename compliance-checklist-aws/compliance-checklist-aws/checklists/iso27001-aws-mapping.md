# ISO 27001:2022 × AWS — Mapeamento de Controles

> Tradução dos controles do Annex A da ISO 27001:2022 para serviços e configurações AWS concretas.  
> Foco nos controles mais relevantes para ambientes cloud com dados pessoais.

---

## Como Ler Esta Tabela

| Coluna | Significado |
|---|---|
| **Controle ISO** | Código e nome do controle no Annex A |
| **Obrigação resumida** | O que a norma exige em linguagem simples |
| **Serviço AWS** | Qual serviço implementa o controle |
| **Configuração específica** | O que exatamente configurar |
| **Como evidenciar** | Como provar em uma auditoria ISO |

---

## Domínio 5 — Controles Organizacionais

| Controle ISO | Obrigação Resumida | Serviço AWS | Configuração Específica | Como Evidenciar |
|---|---|---|---|---|
| **5.3** Segregação de funções | Nenhuma pessoa deve controlar sozinha processos críticos | IAM | Roles separadas por função · Nenhum usuário com Dev + Admin + Audit | Matriz RACI + IAM roles documentadas |
| **5.15** Controle de acesso | Acesso baseado em necessidade de negócio | IAM + AWS Organizations | Políticas de menor privilégio · SCPs · Permission Boundaries | IAM Access Analyzer sem findings |
| **5.17** Autenticação | Senhas seguras e MFA para acessos privilegiados | IAM | MFA obrigatório · SCP DenyWithoutMFA · Senhas fortes no Password Policy | Credential Report: 100% MFA ativo |
| **5.18** Direitos de acesso | Concessão, revisão e revogação formalizadas | IAM + Config | Revisão trimestral de roles · Processo de onboarding/offboarding | Ata trimestral de revisão de acessos |
| **5.26** Resposta a incidentes | Plano documentado e testado | GuardDuty + Security Hub + SNS | Alertas configurados · Runbook documentado | Data do último teste de simulação |
| **5.35** Revisão independente de SI | Auditoria independente periódica | CloudTrail + Config + Security Hub | Trilha de auditoria imutável · Config Rules | Relatório de auditoria externa periódica |

---

## Domínio 8 — Controles Tecnológicos

| Controle ISO | Obrigação Resumida | Serviço AWS | Configuração Específica | Como Evidenciar |
|---|---|---|---|---|
| **8.5** Autenticação segura | Sistemas de autenticação resistentes | IAM + Cognito | MFA · SCP DenyWithoutMFA · Sessões com duração limitada | SCP documentada + Config Rule |
| **8.8** Gestão de vulnerabilidades técnicas | Identificar e remediar vulnerabilidades | Amazon Inspector + Security Hub | Inspector ativo · SLA de remediação definido (crítico=24h) | Relatório Inspector mensal |
| **8.12** Prevenção de vazamento de dados | Detectar e prevenir exfiltração | Amazon Macie + GuardDuty | Macie classificando S3 · GuardDuty detectando exfiltração | Relatório Macie sem dados PII expostos |
| **8.15** Logging | Registrar eventos de segurança relevantes | CloudTrail + VPC Flow Logs + CloudWatch | CloudTrail multi-region · Flow Logs em todas as VPCs | Config Rule: cloud-trail-enabled = COMPLIANT |
| **8.16** Monitoramento | Detectar comportamentos anômalos | GuardDuty + Security Hub + CloudWatch | GuardDuty com alertas SNS · Dashboard Security Hub | Findings tratados dentro do SLA |
| **8.17** Sincronização de relógios | Todos os sistemas com NTP sincronizado | EC2 + RDS | AWS Time Sync Service (169.254.169.123) configurado por padrão | Verificação de drift de clock no CloudWatch |
| **8.20** Segurança de redes | Proteger redes e dispositivos | VPC + Security Groups + NACLs | Arquitetura three-tier · Deny-all padrão · PrivateLink | Config Rule: vpc-sg-open-only-to-authorized-ports |
| **8.24** Uso de criptografia | Proteger confidencialidade e integridade | KMS + ACM + S3 + RDS | CMKs com rotação · TLS 1.2+ · SSE-KMS | Config Rules de criptografia = COMPLIANT |
| **8.25** Ciclo de vida de desenvolvimento seguro | Segurança desde o design (shift-left) | CodeGuru + Inspector + IAM | Análise de código · Least privilege em roles de CI/CD | Relatório CodeGuru + ausência de credenciais hardcoded |

---

## Checklist Rápido ISO 27001:2022

| # | Controle | Status | Evidência |
|---|---|---|---|
| 01 | 5.3 — Segregação de funções implementada | ☐ | |
| 02 | 5.15 — Controle de acesso baseado em menor privilégio | ☐ | |
| 03 | 5.17 — MFA ativo para 100% dos usuários | ☐ | |
| 04 | 5.18 — Revisão trimestral de permissões documentada | ☐ | |
| 05 | 5.26 — Plano de resposta a incidentes testado | ☐ | |
| 06 | 8.8 — Amazon Inspector ativo sem findings críticos | ☐ | |
| 07 | 8.12 — Amazon Macie ativo sem dados PII expostos | ☐ | |
| 08 | 8.15 — CloudTrail multi-region com integridade de log | ☐ | |
| 09 | 8.16 — GuardDuty com alertas para severidade ≥ 7.0 | ☐ | |
| 10 | 8.20 — VPC three-tier com dados em subnet privada | ☐ | |
| 11 | 8.24 — Criptografia SSE-KMS em S3, RDS, EBS, DynamoDB | ☐ | |
| 12 | 8.24 — TLS 1.2+ em todos os ALBs e conexões de banco | ☐ | |

---

*Checklists complementares: [LGPD](lgpd-completo.md) · [BCB 4.893](bcb-4893-financeiro.md) · [CIS Benchmark](cis-benchmark-aws.md)*
