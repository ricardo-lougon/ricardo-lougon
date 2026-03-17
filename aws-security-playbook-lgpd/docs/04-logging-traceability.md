# 04 — Logs e Rastreabilidade

## Base Legal

| Norma | Dispositivo | Obrigação |
|---|---|---|
| LGPD | Art. 37 | Controlador e operador devem manter registro das operações de tratamento |
| Marco Civil da Internet | Art. 13 | Provedores de conexão devem manter registros por 1 ano |
| Marco Civil da Internet | Art. 15 | Provedores de aplicação devem manter registros por 6 meses |
| Res. BCB 4.893/2021 | Art. 4º, VI | Manter registros de incidentes por prazo mínimo de 5 anos |
| ISO 27001:2022 | Controle 8.15 | Logging de eventos de segurança |
| ISO 27001:2022 | Controle 8.17 | Sincronização de relógios (NTP) |

---

## Controle 13 — AWS CloudTrail Multi-Region

### O que é
CloudTrail registra **toda ação realizada na sua conta AWS**: quem fez o quê, quando, de onde. É o log de auditoria central de toda a infraestrutura cloud.

### Por que é obrigação legal
O Art. 37 da LGPD exige que o controlador mantenha "registro das operações de tratamento de dados pessoais". Sem CloudTrail, é impossível provar para a ANPD quem acessou, modificou ou deletou dados pessoais — eliminando qualquer possibilidade de defesa em um processo administrativo.

### Como implementar

**Trail multi-region com proteção de integridade:**
```bash
aws cloudtrail create-trail \
  --name "compliance-trail-lgpd" \
  --s3-bucket-name "meu-bucket-logs-auditoria" \
  --is-multi-region-trail \
  --enable-log-file-validation \
  --include-global-service-events \
  --region sa-east-1
```

**Proteção do bucket de logs (imutabilidade):**
```json
{
  "Rules": [
    {
      "ID": "ProtegerLogsAuditoria",
      "Status": "Enabled",
      "Filter": { "Prefix": "cloudtrail/" },
      "NoncurrentVersionExpiration": { "NoncurrentDays": 1 },
      "ObjectLockConfiguration": {
        "ObjectLockEnabled": "Enabled",
        "Rule": {
          "DefaultRetention": {
            "Mode": "GOVERNANCE",
            "Years": 5
          }
        }
      }
    }
  ]
}
```

> ⚠️ **Crítico:** O bucket de logs do CloudTrail **não pode ter permissão de delete** para nenhuma role operacional. Logs deletados = evidência destruída = agravante em processo ANPD.

**Política de bucket — negar delete dos logs:**
```json
{
  "Statement": [
    {
      "Sid": "NegarDeleteLogs",
      "Effect": "Deny",
      "Principal": "*",
      "Action": [
        "s3:DeleteObject",
        "s3:DeleteObjectVersion",
        "s3:PutLifecycleConfiguration"
      ],
      "Resource": "arn:aws:s3:::meu-bucket-logs-auditoria/cloudtrail/*",
      "Condition": {
        "StringNotEquals": {
          "aws:PrincipalArn": "arn:aws:iam::ACCOUNT_ID:role/LogAdminRole"
        }
      }
    }
  ]
}
```

### Retenção legal dos logs

| Tipo de log | Retenção online | Retenção arquivo (Glacier) | Base legal |
|---|---|---|---|
| CloudTrail (API calls) | 1 ano (S3 Standard) | 5 anos (S3 Glacier) | BCB 4.893, Art. 4º VI |
| VPC Flow Logs | 90 dias | 1 ano | ISO 27001 |
| CloudWatch Logs (aplicação) | 90 dias | 1 ano | LGPD Art. 37 |
| RDS logs | 30 dias | 1 ano | LGPD Art. 37 |

### Evidência para auditoria
- AWS Config Rule: `cloud-trail-enabled` = COMPLIANT
- AWS Config Rule: `cloudtrail-s3-dataevents-enabled` = COMPLIANT
- Verificação de integridade dos logs via `aws cloudtrail validate-logs`

### Criticidade: 🔴 Alta

---

## Controle 14 — VPC Flow Logs

### O que é
VPC Flow Logs registra todo o tráfego de rede que entra e sai das interfaces de rede da VPC — incluindo tentativas de conexão bloqueadas pelos Security Groups.

### Por que é obrigação legal
Em caso de incidente de segurança com dados pessoais, a ANPD pode exigir evidências sobre o vetor de ataque. Sem Flow Logs, é impossível rastrear de onde veio o acesso indevido, impedindo o cumprimento do dever de notificação fundamentado (Art. 48 da LGPD).

### Como implementar

**Habilitar Flow Logs para toda a VPC:**
```bash
aws ec2 create-flow-logs \
  --resource-type VPC \
  --resource-ids vpc-xxxxxxxx \
  --traffic-type ALL \
  --log-destination-type cloud-watch-logs \
  --log-group-name "/aws/vpc/flowlogs" \
  --deliver-logs-permission-arn arn:aws:iam::ACCOUNT_ID:role/FlowLogsRole
```

**Campos recomendados para conformidade:**
```
${version} ${account-id} ${interface-id} ${srcaddr} ${dstaddr}
${srcport} ${dstport} ${protocol} ${packets} ${bytes}
${windowstart} ${windowend} ${action} ${log-status}
${vpc-id} ${subnet-id} ${instance-id} ${tcp-flags}
```

### Evidência para auditoria
- Flow Logs ativos em todas as VPCs da conta
- AWS Config Rule: `vpc-flow-logs-enabled` = COMPLIANT
- Retenção configurada conforme tabela do Controle 13

### Criticidade: 🟡 Média-Alta

---

## Controle 15 — AWS Config — Registro Contínuo de Configurações

### O que é
AWS Config mantém um histórico completo de todas as mudanças de configuração dos recursos AWS — quem mudou o quê, quando, e qual era o estado anterior.

### Por que é obrigação legal
Complementa o CloudTrail (que registra *ações*) com o *estado* dos recursos. Para provar conformidade em uma auditoria, é necessário demonstrar não apenas que as políticas existem hoje, mas que **sempre existiram** durante o período auditado.

### Como implementar

**Habilitar AWS Config com recorder completo:**
```bash
aws configservice put-configuration-recorder \
  --configuration-recorder name=default,roleARN=arn:aws:iam::ACCOUNT_ID:role/ConfigRole \
  --recording-group allSupported=true,includeGlobalResourceTypes=true

aws configservice put-delivery-channel \
  --delivery-channel name=default,s3BucketName=meu-bucket-config,configSnapshotDeliveryProperties="{deliveryFrequency=TwentyFour_Hours}"

aws configservice start-configuration-recorder \
  --configuration-recorder-name default
```

**Config Rules recomendadas para LGPD:**
```bash
# Verificar criptografia S3
aws configservice put-config-rule --config-rule file://rules/s3-encryption.json

# Verificar MFA na root
aws configservice put-config-rule --config-rule file://rules/root-mfa.json

# Verificar CloudTrail ativo
aws configservice put-config-rule --config-rule file://rules/cloudtrail-enabled.json

# Verificar logs de acesso S3
aws configservice put-config-rule --config-rule file://rules/s3-access-logging.json
```

### Evidência para auditoria
- Config Recorder ativo e cobrindo todos os recursos
- Histórico de conformidade exportado para períodos de auditoria
- Zero recursos em estado NON_COMPLIANT para regras críticas

### Criticidade: 🔴 Alta

---

## Controle 16 — AWS Security Hub — Visão Consolidada de Conformidade

### O que é
Security Hub agrega findings de segurança de todos os serviços AWS (GuardDuty, Macie, Config, Inspector, Access Analyzer) em um painel único, com pontuação de conformidade por framework.

### Por que é obrigação legal
O Art. 4º, VI da Res. BCB 4.893/2021 exige "testes e varreduras periódicos para detecção de vulnerabilidades". O Security Hub automatiza essa verificação continuamente e gera evidências de conformidade com os frameworks CIS AWS Benchmark e NIST CSF.

### Como implementar

**Habilitar Security Hub com padrões de conformidade:**
```bash
# Habilitar Security Hub
aws securityhub enable-security-hub \
  --enable-default-standards \
  --region sa-east-1

# Verificar padrões ativos
aws securityhub describe-standards \
  --region sa-east-1
```

**Padrões recomendados para ativar:**
- ✅ CIS AWS Foundations Benchmark v1.4.0
- ✅ AWS Foundational Security Best Practices
- ✅ NIST SP 800-53 Rev. 5 (se aplicável)
- ✅ PCI DSS v3.2.1 (para organizações do setor financeiro)

### Evidência para auditoria
- Score de conformidade do CIS Benchmark documentado mensalmente
- Processo de tratamento de findings críticos (SLA definido: crítico = 24h, alto = 7 dias)
- Relatório de tendência de conformidade ao longo do tempo

### Criticidade: 🔴 Alta

---

## Referências

- [LGPD — Art. 37 (registros de tratamento)](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [Marco Civil da Internet — Arts. 13 e 15](https://www.planalto.gov.br/ccivil_03/_ato2011-2014/2014/lei/l12965.htm)
- [AWS CloudTrail Best Practices](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/best-practices-security.html)
- [AWS Security Hub](https://docs.aws.amazon.com/securityhub/latest/userguide/what-is-securityhub.html)

---

*Anterior: [03 — Criptografia](03-encryption-data-protection.md) · Próximo: [05 — Resposta a Incidentes](05-incident-response.md)*
