# Matriz RACI — Gestão de Identidades e Acesso a Dados

> **R** = Responsável (executa) · **A** = Aprovador (autoriza) · **C** = Consultado · **I** = Informado

---

## Atividades de Gestão de Acesso

| Atividade | Security Team | DPO | CISO | Gestor Direto | Dev/Ops | Auditoria |
|---|---|---|---|---|---|---|
| Criar nova role IAM | R | C | A | C | — | I |
| Conceder acesso a dados pessoais | C | A | I | R | — | I |
| Revogar acesso de colaborador desligado | R | I | I | A | — | I |
| Revisão mensal de credenciais | R | I | I | — | — | I |
| Revisão trimestral de permissões | R | A | I | C | — | I |
| Aprovar uso da role IncidentResponder | R | I | A | — | — | I |
| Notificar ANPD em incidente | C | R | A | — | — | I |
| Aplicar SCP em nova OU | R | C | A | — | — | I |
| Revisar política IAM de nova feature | R | C | A | C | R | — |
| Detectar escalada de privilégios | R | I | A | — | — | I |

---

## Atividades de Resposta a Incidentes (LGPD Art. 48)

| Etapa | Security Team | DPO | CISO | Jurídico | Gestor |
|---|---|---|---|---|---|
| Detectar e triar incidente | R | I | I | — | I |
| Conter o incidente (AWS) | R | C | A | — | I |
| Avaliar se dados pessoais foram afetados | R | A | I | C | I |
| Decidir se notifica ANPD | C | R | A | A | I |
| Redigir comunicado à ANPD | C | R | A | A | — |
| Notificar titulares afetados | C | R | A | C | — |
| Documentar lições aprendidas | R | C | A | — | C |

---

## Responsáveis por Tipo de Dado

| Tipo de dado | Controlador (LGPD) | Operador AWS | Acesso autorizado |
|---|---|---|---|
| Dados pessoais comuns (nome, e-mail) | Organização | AWS (modelo compartilhado) | DPOOfficer, ComplianceAnalyst (metadados) |
| Dados pessoais sensíveis | Organização | AWS (modelo compartilhado) | DPOOfficer apenas |
| Dados financeiros de clientes | Organização | AWS (modelo compartilhado) | DPOOfficer, IncidentResponder (em incidentes) |
| Logs de auditoria (CloudTrail) | Organização | AWS (armazenamento) | SecurityAuditor, ComplianceAnalyst, IncidentResponder |
| Credenciais e secrets | Organização | AWS Secrets Manager | Aplicação via role, SecurityTeam |
| Dados pseudonimizados (analytics) | Organização | AWS (modelo compartilhado) | DataEngineer |

---

## Referências Legais desta Matriz

- **LGPD Art. 41** — Obrigações do Encarregado (DPO): ponto focal para titulares e ANPD
- **LGPD Art. 42** — Responsabilidade do controlador por danos causados pelo tratamento
- **LGPD Art. 48** — DPO como responsável pela comunicação de incidentes
- **ISO 27001:2022 Controle 5.3** — Segregação de funções: ninguém deve acumular papéis incompatíveis
- **Res. BCB 4.893/2021 Art. 4º** — Responsabilidades do cargo de CISO em instituições financeiras
