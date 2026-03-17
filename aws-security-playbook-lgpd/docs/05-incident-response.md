# 05 — Resposta a Incidentes e Notificação à ANPD

## Base Legal

| Norma | Dispositivo | Obrigação |
|---|---|---|
| LGPD | Art. 48 | Comunicar à ANPD e ao titular incidentes que possam acarretar risco ou dano relevante |
| LGPD | Art. 48, §1º | Prazo de comunicação deve ser "em prazo razoável" — regulamentado pela ANPD como 72 horas |
| LGPD | Art. 48, §2º | Comunicação deve conter: natureza dos dados, titulares afetados, medidas adotadas |
| Res. BCB 4.893/2021 | Art. 4º, VIII | Procedimentos de resposta a incidentes documentados e testados |
| ISO 27001:2022 | Controle 5.26 | Resposta a incidentes de segurança da informação |
| NIST CSF 2.0 | RS (Respond) | Plano de resposta, comunicação, análise e mitigação |

---

## Controle 17 — Runbook de Resposta a Incidentes (7 Etapas)

### O que é
Procedimento passo-a-passo para responder a incidentes de segurança que envolvam dados pessoais, cumprindo as obrigações legais dentro do prazo de 72 horas da ANPD.

### Linha do tempo legal

```
HORA 0    │  Detecção do incidente
          │
HORA 0-4  │  ETAPA 1: Triagem e classificação
          │  → Confirmar se dados pessoais foram afetados
          │
HORA 4-8  │  ETAPA 2: Contenção imediata
          │  → Isolar sistemas comprometidos
          │
HORA 8-24 │  ETAPA 3: Preservação de evidências
          │  → Snapshot, logs, IOCs documentados
          │
HORA 24   │  ETAPA 4: Avaliação de impacto
   ┌──────│  → Quantificar titulares afetados, tipo de dados, risco
   │      │
HORA 24-48│  ETAPA 5: Notificação interna (DPO, jurídico, C-level)
   │      │
HORA 48-72│  ETAPA 6: Notificação à ANPD (se risco relevante)
   └──────│  → Preencher formulário ANPD + notificar titulares se necessário
          │
PÓS-72h  │  ETAPA 7: Erradicação, recuperação e lições aprendidas
```

---

### ETAPA 1 — Triagem e Classificação

**Perguntas de triagem (responder nas primeiras 4 horas):**

```
□ Dados pessoais foram acessados, vazados ou corrompidos?
□ Quais categorias de dados? (comum / sensível / financeiro / de criança)
□ Quantos titulares estimadamente afetados?
□ O acesso foi interno ou externo?
□ O incidente ainda está ativo?

CLASSIFICAÇÃO:
  CRÍTICO  → Dados sensíveis (Art. 5º XI LGPD) ou >10.000 titulares
  ALTO     → Dados pessoais comuns, <10.000 titulares
  MÉDIO    → Acesso não confirmado, investigação em andamento
  BAIXO    → Evento de segurança sem dados pessoais envolvidos
```

---

### ETAPA 2 — Contenção Imediata na AWS

**Isolamento de instância EC2 comprometida:**
```bash
# 1. Criar Security Group de quarentena (sem tráfego entrada/saída)
aws ec2 create-security-group \
  --group-name "QUARENTENA-$(date +%Y%m%d)" \
  --description "Isolamento de instancia comprometida" \
  --vpc-id vpc-xxxxxxxx

# 2. Remover Security Groups existentes e aplicar quarentena
aws ec2 modify-instance-attribute \
  --instance-id i-xxxxxxxx \
  --groups sg-QUARENTENA

# 3. Snapshot forense antes de qualquer ação destrutiva
aws ec2 create-snapshot \
  --volume-id vol-xxxxxxxx \
  --description "FORENSE-INCIDENTE-$(date +%Y%m%d-%H%M)"
```

**Revogar credenciais comprometidas:**
```bash
# Desativar access key comprometida imediatamente
aws iam update-access-key \
  --access-key-id AKIAXXXXXXXXXXXXXXXX \
  --status Inactive

# Invalidar todas as sessões ativas do usuário/role
aws iam update-user \
  --user-name usuario-comprometido

# Revogar sessões de role assumida
# Adicionar política inline de negação com data/hora
```

---

### ETAPA 3 — Preservação de Evidências

**Checklist de preservação:**
```
□ Snapshot EBS dos volumes afetados (imutável)
□ Export dos logs CloudTrail do período do incidente
□ VPC Flow Logs do período (capturar tráfego suspeito)
□ CloudWatch Logs da aplicação
□ Registros do GuardDuty e Security Hub
□ Capturas de tela com timestamps
□ Cadeia de custódia documentada (quem acessou as evidências e quando)
```

**Exportar logs CloudTrail do período:**
```bash
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=Username,AttributeValue=usuario-suspeito \
  --start-time "2025-01-01T00:00:00Z" \
  --end-time "2025-01-02T23:59:59Z" \
  --output json > evidencias/cloudtrail-incidente-$(date +%Y%m%d).json
```

---

### ETAPA 4 — Avaliação de Impacto

**Template de avaliação:**
```
RELATÓRIO DE IMPACTO — INCIDENTE [ID]
Data/hora detecção: _______________
Data/hora início estimado: _______________

DADOS AFETADOS:
  Categorias: [ ] Nome  [ ] CPF  [ ] E-mail  [ ] Financeiro
              [ ] Saúde [ ] Biométrico  [ ] Localização  [ ] Outro: ___
  
  Sensíveis (Art. 5º XI LGPD)?  [ ] Sim  [ ] Não
  Dados de crianças/adolescentes? [ ] Sim  [ ] Não

TITULARES AFETADOS:
  Número estimado: _______________
  Perfil: [ ] Clientes  [ ] Funcionários  [ ] Terceiros

VETOR DE ACESSO:
  [ ] Credencial comprometida
  [ ] Vulnerabilidade técnica
  [ ] Erro de configuração
  [ ] Ameaça interna
  [ ] Outro: _______________

RISCO AOS TITULARES:
  [ ] Discriminação    [ ] Dano financeiro    [ ] Dano reputacional
  [ ] Fraude de identidade    [ ] Outro: _______________

NOTIFICAÇÃO ANPD NECESSÁRIA? [ ] Sim (prosseguir Etapa 6)  [ ] Não (justificar)
```

---

### ETAPA 5 — Notificação Interna

**Cadeia de comunicação (preencher com os contatos da sua organização):**

```
NÍVEL 1 (imediato — 0 a 4 horas):
  □ Responsável de Segurança da Informação / CISO
  □ DPO (Encarregado de Proteção de Dados)

NÍVEL 2 (4 a 24 horas):
  □ Equipe jurídica
  □ CEO / C-Level (para incidentes críticos)
  □ Equipe de TI e cloud operations

NÍVEL 3 (24 a 48 horas):
  □ Relações públicas (se houver risco de exposição na mídia)
  □ Seguro cibernético (acionar cobertura se houver)
  □ Conselho administrativo (se aplicável)
```

---

### ETAPA 6 — Notificação à ANPD (Prazo: 72 horas)

**Quando notificar:**
A ANPD deve ser notificada quando o incidente puder "acarretar risco ou dano relevante aos titulares" (Art. 48 LGPD). Exemplos que **sempre** exigem notificação:
- Dados sensíveis (saúde, biometria, origem racial, religião, orientação sexual)
- Dados financeiros com potencial de fraude
- Volume significativo de titulares (>500 recomendado como threshold conservador)
- Dados de crianças e adolescentes

**Informações obrigatórias na notificação (Art. 48, §2º LGPD):**
```
1. Natureza dos dados pessoais afetados
2. Informações sobre os titulares envolvidos
3. Indicação das medidas técnicas e de segurança utilizadas
4. Riscos relacionados ao incidente
5. Motivos da demora (se a comunicação não for imediata)
6. Medidas adotadas ou a serem adotadas para reverter ou mitigar os efeitos
```

**Canal de notificação:** Portal Gov.br — Sistema ANPD  
**URL:** https://www.gov.br/anpd/pt-br/assuntos/incidentes-de-seguranca

---

### ETAPA 7 — Erradicação, Recuperação e Lições Aprendidas

**Checklist pós-incidente:**
```
ERRADICAÇÃO:
□ Vetor de acesso identificado e eliminado
□ Malware/backdoors removidos e confirmados
□ Credenciais comprometidas rotacionadas
□ Patches de segurança aplicados

RECUPERAÇÃO:
□ Sistemas restaurados a partir de backups limpos verificados
□ Monitoramento intensificado por 30 dias pós-incidente
□ Testes de integridade dos dados restaurados

DOCUMENTAÇÃO (obrigatória — BCB 4.893 exige 5 anos de retenção):
□ Relatório final do incidente
□ Linha do tempo completa com evidências
□ Ações tomadas e responsáveis
□ Notificações enviadas (ANPD, titulares, BCB se aplicável)
□ Lições aprendidas e melhorias implementadas
```

---

## Controle 18 — Amazon GuardDuty — Detecção Automatizada de Ameaças

### O que é
GuardDuty usa machine learning para detectar comportamentos anômalos na conta AWS: acessos de IPs maliciosos, exfiltração de dados, movimentação lateral, criptomineração, etc.

### Alertas críticos para configurar (SNS → e-mail do time de segurança)

```bash
# Criar tópico SNS para alertas críticos
aws sns create-topic --name "alertas-seguranca-criticos"

# Event Bridge rule para findings de severidade ALTA do GuardDuty
aws events put-rule \
  --name "GuardDuty-High-Severity" \
  --event-pattern '{
    "source": ["aws.guardduty"],
    "detail-type": ["GuardDuty Finding"],
    "detail": {
      "severity": [{"numeric": [">=", 7.0]}]
    }
  }'
```

**Findings que exigem resposta imediata (podem indicar vazamento LGPD):**
- `UnauthorizedAccess:IAMUser/ConsoleLogin` — acesso à console de IP suspeito
- `Exfiltration:S3/ObjectRead.Unusual` — leitura massiva incomum de objetos S3
- `Impact:S3/MaliciousIPCaller` — acesso ao S3 de IP malicioso conhecido
- `UnauthorizedAccess:EC2/TorIPCaller` — acesso via rede Tor

### Criticidade: 🔴 Alta

---

## Referências

- [LGPD — Art. 48 (notificação de incidentes)](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [Resolução ANPD CD/ANPD nº 15/2024 — Comunicação de Incidentes](https://www.gov.br/anpd/pt-br)
- [Resolução BCB 4.893/2021 — Art. 4º VIII](https://www.bcb.gov.br)
- [AWS Security Incident Response Guide](https://docs.aws.amazon.com/whitepapers/latest/aws-security-incident-response-guide/welcome.html)
- [NIST SP 800-61 — Computer Security Incident Handling Guide](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-61r2.pdf)

---

*Anterior: [04 — Logs e Rastreabilidade](04-logging-traceability.md) · Ver também: [Checklist Completo](../checklists/lgpd-aws-26-controles.md)*
