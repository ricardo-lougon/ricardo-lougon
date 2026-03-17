# 03 — Criptografia e Proteção de Dados

## Base Legal

| Norma | Dispositivo | Obrigação |
|---|---|---|
| LGPD | Art. 46 | Medidas técnicas para proteger dados de acessos não autorizados e situações acidentais |
| LGPD | Art. 13, §4º | Pseudonimização como técnica de segurança reconhecida |
| Res. BCB 4.893/2021 | Art. 4º, IV | Criptografia de dados em trânsito e em repouso |
| ISO 27001:2022 | Controle 8.24 | Uso de criptografia |
| PCI DSS v3.2.1 | Req. 3.4 | Dados de cartão devem ser criptografados em repouso |

---

## Controle 09 — Criptografia em Repouso com SSE-KMS

### O que é
Server-Side Encryption com AWS KMS garante que todos os dados armazenados sejam criptografados automaticamente, usando chaves gerenciadas com auditoria completa.

### Por que é obrigação legal
O Art. 46 da LGPD exige medidas técnicas para proteger dados de "acessos não autorizados e de situações acidentais ou ilícitas de destruição, perda, alteração". Um disco ou bucket S3 sem criptografia, se acessado indevidamente, expõe os dados em claro — falha direta de conformidade. A Res. BCB 4.893/2021 torna a criptografia em repouso **explicitamente obrigatória** para o setor financeiro.

### Serviços e implementação

**S3 — Criptografia padrão do bucket:**
```json
{
  "Rules": [
    {
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "aws:kms",
        "KMSMasterKeyID": "arn:aws:kms:sa-east-1:ACCOUNT_ID:key/KEY_ID"
      },
      "BucketKeyEnabled": true
    }
  ]
}
```

**RDS — Ativar criptografia na criação:**
```bash
aws rds create-db-instance \
  --db-instance-identifier meu-banco-dados-pessoais \
  --storage-encrypted \
  --kms-key-id arn:aws:kms:sa-east-1:ACCOUNT_ID:key/KEY_ID \
  --region sa-east-1
```

> ⚠️ **Atenção:** A criptografia do RDS **não pode ser ativada após a criação**. Deve ser planejada antes do provisionamento.

**EBS — Criptografia padrão na conta:**
```bash
# Habilitar criptografia padrão para todos os novos volumes EBS
aws ec2 enable-ebs-encryption-by-default \
  --region sa-east-1
```

**DynamoDB — Criptografia com CMK:**
```bash
aws dynamodb create-table \
  --table-name DadosPessoais \
  --sse-specification Enabled=true,SSEType=KMS,KMSMasterKeyId=KEY_ID \
  --region sa-east-1
```

### Gestão de CMKs (Customer Managed Keys)

**Política recomendada para CMK de dados pessoais:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Administracao da chave — apenas security team",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::ACCOUNT_ID:role/SecurityAdminRole"
      },
      "Action": [
        "kms:Create*",
        "kms:Describe*",
        "kms:Enable*",
        "kms:List*",
        "kms:Put*",
        "kms:Update*",
        "kms:Revoke*",
        "kms:Disable*",
        "kms:Get*",
        "kms:Delete*",
        "kms:ScheduleKeyDeletion",
        "kms:CancelKeyDeletion"
      ],
      "Resource": "*"
    },
    {
      "Sid": "Uso da chave — apenas aplicacao",
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::ACCOUNT_ID:role/AppRole"
      },
      "Action": [
        "kms:Decrypt",
        "kms:GenerateDataKey",
        "kms:DescribeKey"
      ],
      "Resource": "*"
    }
  ]
}
```

### Evidência para auditoria
- AWS Config Rule: `s3-default-encryption-kms` = COMPLIANT
- AWS Config Rule: `rds-storage-encrypted` = COMPLIANT
- AWS Config Rule: `ec2-ebs-encryption-by-default` = COMPLIANT
- Inventário de CMKs com descrição de qual dado protege e quem tem acesso

### Criticidade: 🔴 Alta

---

## Controle 10 — Criptografia em Trânsito (TLS 1.2+)

### O que é
Garantir que nenhum dado pessoal trafegue em texto claro — toda comunicação deve usar TLS versão 1.2 ou superior.

### Por que é obrigação legal
A Res. BCB 4.893/2021 e o Art. 46 da LGPD exigem proteção dos dados em transmissão. TLS 1.0 e 1.1 possuem vulnerabilidades conhecidas e não são considerados controles adequados por padrões como PCI DSS e ISO 27001.

### Como implementar na AWS

**S3 — Negar acesso HTTP (não-HTTPS):**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyHTTP",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": [
        "arn:aws:s3:::meu-bucket",
        "arn:aws:s3:::meu-bucket/*"
      ],
      "Condition": {
        "Bool": {
          "aws:SecureTransport": "false"
        }
      }
    }
  ]
}
```

**ALB — Política de segurança TLS 1.2:**
```bash
aws elbv2 create-listener \
  --load-balancer-arn ARN_DO_ALB \
  --protocol HTTPS \
  --port 443 \
  --ssl-policy ELBSecurityPolicy-TLS13-1-2-2021-06 \
  --certificates CertificateArn=ARN_DO_CERTIFICADO
```

**RDS — Forçar SSL:**
```sql
-- Para PostgreSQL: definir parâmetro no Parameter Group
rds.force_ssl = 1

-- Para MySQL:
require_secure_transport = ON
```

### Evidência para auditoria
- AWS Config Rule: `alb-http-to-https-redirection-check` = COMPLIANT
- Teste de conectividade confirmando rejeição de TLS 1.0/1.1
- Política de bucket S3 com DenyHTTP documentada

### Criticidade: 🔴 Alta

---

## Controle 11 — Pseudonimização de Dados Pessoais

### O que é
Pseudonimização é o processo de substituir identificadores diretos (CPF, nome, e-mail) por tokens ou identificadores artificiais, de forma que os dados não possam ser atribuídos a uma pessoa sem informação adicional mantida separadamente.

### Por que é obrigação legal
O Art. 13, §4º da LGPD reconhece a pseudonimização como técnica de segurança. Dados pseudonimizados recebem tratamento regulatório mais flexível e demonstram maturidade de proteção de dados perante a ANPD.

### Padrão de implementação na AWS

```
Arquitetura de pseudonimização:

Dado original:              Dado armazenado na aplicação:
CPF: 123.456.789-00    →    token_id: a7f3d291-bc04-4e1a
Nome: João Silva       →    token_id: a7f3d291-bc04-4e1a
E-mail: joao@x.com    →    token_id: a7f3d291-bc04-4e1a

Tabela de mapeamento (separada, acesso restrito ao DPO/Security):
token_id              →    dados_reais (criptografado com CMK separada)
a7f3d291-bc04-4e1a    →    {cpf: "123...", nome: "João...", email: "joao@..."}
```

**Serviços AWS recomendados:**
- **Amazon Macie** — descoberta automática de dados pessoais em S3 não pseudonimizados
- **AWS KMS** — chave separada para a tabela de mapeamento, com acesso mínimo
- **AWS Secrets Manager** — armazenamento seguro de chaves de pseudonimização

### Evidência para auditoria
- Política documentada de quais campos são pseudonimizados
- Comprovação de que tabela de mapeamento usa CMK separada
- Relatório do Amazon Macie sem findings de dados pessoais expostos

### Criticidade: 🟡 Média-Alta

---

## Controle 12 — Rotação Automática de Chaves e Secrets

### O que é
Credenciais de banco de dados, API keys e chaves criptográficas devem ser rotacionadas automaticamente, sem intervenção manual.

### Como implementar

**AWS Secrets Manager — Rotação automática de credenciais RDS:**
```bash
aws secretsmanager rotate-secret \
  --secret-id "prod/database/credentials" \
  --rotation-rules AutomaticallyAfterDays=30
```

**KMS — Rotação anual automática de CMKs:**
```bash
aws kms enable-key-rotation \
  --key-id arn:aws:kms:sa-east-1:ACCOUNT_ID:key/KEY_ID
```

### Evidência para auditoria
- AWS Config Rule: `secretsmanager-rotation-enabled-check` = COMPLIANT
- Relatório de CMKs com rotação ativa habilitada
- Zero credenciais hardcoded em código (verificado via Amazon CodeGuru ou git-secrets)

### Criticidade: 🟡 Média-Alta

---

## Referências

- [LGPD — Art. 46 e Art. 13](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [AWS KMS Best Practices](https://docs.aws.amazon.com/kms/latest/developerguide/best-practices.html)
- [AWS S3 Encryption](https://docs.aws.amazon.com/AmazonS3/latest/userguide/serv-side-encryption.html)
- [Amazon Macie](https://docs.aws.amazon.com/macie/latest/user/what-is-macie.html)

---

*Anterior: [02 — VPC](02-vpc-network-security.md) · Próximo: [04 — Logs e Rastreabilidade](04-logging-traceability.md)*
