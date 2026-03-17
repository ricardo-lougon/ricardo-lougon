# Template — Relatório de Conformidade de Dados para a Diretoria

> **Instruções de uso:** Preencha as seções marcadas com `[ ]`. Este relatório é para comunicação executiva — use linguagem de negócio, não técnica. Inclua o relatório técnico completo como anexo.

---

# RELATÓRIO DE CONFORMIDADE COM A LGPD
## Período: [MÊS/ANO] — Ambiente AWS

**Preparado por:** [Nome do DPO / Analista de Compliance]  
**Data:** ____/____/________  
**Classificação:** [Confidencial / Interno]  
**Próxima revisão:** ____/____/________

---

## 1. Resumo Executivo

[2-3 parágrafos em linguagem não-técnica descrevendo o estado geral de conformidade, principais conquistas do período e riscos que requerem atenção da diretoria]

**Score geral de conformidade:** [___]% ([___] de 30 controles LGPD conformes)

| Status | Indicador |
|---|---|
| 🟢 Conformidade geral | [___]% |
| 🔴 Controles críticos não-conformes | [___] |
| 🟡 Controles em remediação | [___] |
| 📅 Próxima auditoria completa | [data] |

---

## 2. Destaques do Período

### ✅ Melhorias implementadas
- [ex: Criptografia SSE-KMS habilitada em todos os buckets S3 de produção]
- [ex: MFA obrigatório configurado para todos os 47 usuários IAM]
- [ex: Plano de resposta a incidentes testado com simulação em dd/mm/aaaa]

### ⚠️ Riscos identificados que requerem decisão da diretoria

**[Risco 1 — ex: Contrato com fornecedor X sem cláusula LGPD]**  
Impacto: Responsabilidade solidária por eventual vazamento de dados pelo fornecedor  
Custo de remediação: [baixo/médio/alto]  
Prazo recomendado: [30/60/90 dias]  
Decisão necessária: [ ] Aprovar negociação de aditivo contratual

**[Risco 2 — ex: Backup de dados de clientes replicado para região EUA]**  
Impacto: Transferência internacional de dados sem garantias adequadas (LGPD Art. 33)  
Custo de remediação: [baixo/médio/alto]  
Prazo recomendado: [30/60/90 dias]  
Decisão necessária: [ ] Aprovar migração de backup para sa-east-1

---

## 3. Incidentes de Segurança no Período

| # incidentes | Notificações ANPD enviadas | Titulares afetados | Status |
|---|---|---|---|
| [___] | [___] | [___] | [Todos encerrados / [N] em investigação] |

[Se houver incidentes: descrever brevemente em 2-3 linhas cada, com data, natureza dos dados afetados, ações tomadas e status atual]

[Se não houver incidentes: "Nenhum incidente de segurança com dados pessoais foi registrado no período."]

---

## 4. Requisições de Titulares Atendidas

| Tipo de requisição | Qtd recebidas | Qtd atendidas | Prazo médio | Dentro do prazo legal? |
|---|---|---|---|---|
| Acesso aos dados | [___] | [___] | [___] dias | [Sim/Não] |
| Correção de dados | [___] | [___] | [___] dias | [Sim/Não] |
| Exclusão de dados | [___] | [___] | [___] dias | [Sim/Não] |
| Portabilidade | [___] | [___] | [___] dias | [Sim/Não] |
| Revogação de consentimento | [___] | [___] | [___] dias | [Sim/Não] |

> **Referência legal:** LGPD Art. 18 — prazo razoável para atendimento (ANPD orienta máximo 15 dias úteis)

---

## 5. Plano de Remediação — Próximos 90 Dias

| Ação | Responsável | Prazo | Investimento | Status |
|---|---|---|---|---|
| [Ação 1] | [Nome/Área] | [data] | [R$ ou horas] | [ ] Pendente |
| [Ação 2] | [Nome/Área] | [data] | [R$ ou horas] | [ ] Em andamento |
| [Ação 3] | [Nome/Área] | [data] | [R$ ou horas] | [ ] Concluído |

---

## 6. Contexto Regulatório — Novidades da ANPD

[Atualizar com comunicados recentes da ANPD, novas resoluções, multas aplicadas a outras organizações que servem como referência do risco regulatório]

---

## Assinaturas

| Papel | Nome | Assinatura | Data |
|---|---|---|---|
| DPO / Encarregado | | | |
| CISO / Segurança da Informação | | | |
| Diretor responsável | | | |

---

**Anexos:**
- [ ] Relatório técnico completo (checklist de 30 controles)
- [ ] Relatório AWS Security Hub do período
- [ ] Relatório Amazon Macie do período
- [ ] Evidências de controles críticos

---

*Template mantido por: Ricardo Neves Lougon — github.com/ricardolougon/compliance-checklist-aws*
