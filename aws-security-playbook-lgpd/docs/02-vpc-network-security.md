# 02 — Segurança de Rede e Residência de Dados (VPC)

## Base Legal

| Norma | Dispositivo | Obrigação |
|---|---|---|
| LGPD | Art. 33 | Transferência internacional de dados exige garantias adequadas |
| LGPD | Art. 46 | Medidas técnicas para proteger dados de acessos não autorizados |
| Res. BCB 4.893/2021 | Art. 4º, III | Dados de clientes de instituições financeiras devem ser mantidos no Brasil |
| NIST CSF 2.0 | PR.AC-5 | Proteção de integridade de rede e segmentação |

---

## Controle 05 — Residência de Dados em sa-east-1 (São Paulo)

### O que é
Garantir que todos os dados pessoais e sensíveis sejam armazenados e processados exclusivamente na região AWS `sa-east-1` (São Paulo, Brasil), impedindo replicação ou transferência automática para regiões estrangeiras.

### Por que é obrigação legal
O Art. 33 da LGPD restringe a transferência internacional de dados pessoais. Para instituições reguladas pelo Banco Central, a Resolução BCB 4.893/2021 é ainda mais explícita: dados de clientes **devem** permanecer em território nacional. Usar regiões fora do Brasil sem as salvaguardas adequadas configura infração direta.

### Como implementar na AWS

**SCP para bloquear todas as regiões exceto sa-east-1**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyAllRegionsExceptBrazil",
      "Effect": "Deny",
      "NotAction": [
        "iam:*",
        "organizations:*",
        "route53:*",
        "budgets:*",
        "waf:*",
        "cloudfront:*",
        "globalaccelerator:*",
        "importexport:*",
        "support:*",
        "trustedadvisor:*"
      ],
      "Resource": "*",
      "Condition": {
        "StringNotEquals": {
          "aws:RequestedRegion": "sa-east-1"
        }
      }
    }
  ]
}
```

> **Nota:** Os serviços globais listados em `NotAction` (IAM, Route53, etc.) são necessários pois não possuem escopo regional — bloqueá-los quebraria a conta.

### Evidência para auditoria
- SCP ativa e aplicada a todas as OUs da organização
- AWS Config Rule: `desired-instance-type` verificando região de todos os recursos
- Relatório mensal de inventário de recursos por região

### Criticidade: 🔴 Alta (crítico para setor financeiro)

---

## Controle 06 — Arquitetura VPC Three-Tier

### O que é
Separação da infraestrutura em três camadas de rede isoladas: pública, privada (aplicação) e privada (dados). Dados pessoais nunca ficam em sub-redes públicas.

### Por que é obrigação legal
O Art. 46 da LGPD exige medidas de segurança "aptas a proteger os dados pessoais". Expor bancos de dados ou sistemas de armazenamento de dados pessoais em sub-redes com acesso direto à internet é falha de segurança técnica que configura descumprimento.

### Arquitetura

```
Internet Gateway
        │
        ▼
┌─────────────────────────────┐
│   Subnet Pública (AZ-a/b)   │  ← Load Balancer, NAT Gateway apenas
│   CIDR: 10.0.1.0/24         │    Nenhum dado pessoal aqui
└─────────────┬───────────────┘
              │
              ▼
┌─────────────────────────────┐
│   Subnet Privada — App       │  ← EC2, ECS, Lambda com a aplicação
│   CIDR: 10.0.2.0/24         │    Sem acesso direto à internet
└─────────────┬───────────────┘
              │
              ▼
┌─────────────────────────────┐
│   Subnet Privada — Dados     │  ← RDS, DynamoDB, S3 com dados pessoais
│   CIDR: 10.0.3.0/24         │    Acessível SOMENTE pela camada de app
└─────────────────────────────┘
```

### Regras de Security Groups

**Load Balancer (camada pública):**
```
Inbound:  443 (HTTPS) — 0.0.0.0/0
Inbound:  80 (HTTP)   — 0.0.0.0/0 → redirecionar para 443
Outbound: 8080        — Security Group da camada de app apenas
```

**Aplicação (camada privada):**
```
Inbound:  8080 — Security Group do Load Balancer apenas
Outbound: 5432 (PostgreSQL) — Security Group da camada de dados apenas
Outbound: 443  — 0.0.0.0/0 (para chamadas a APIs externas via NAT)
```

**Dados — RDS (camada de dados):**
```
Inbound:  5432 — Security Group da camada de aplicação apenas
Outbound: Nenhuma regra de saída
```

### Evidência para auditoria
- Diagrama de arquitetura versionado neste repositório
- AWS Config Rule: `vpc-sg-open-only-to-authorized-ports` = COMPLIANT
- Security Hub: nenhum finding de "Security group allows unrestricted access"

### Criticidade: 🔴 Alta

---

## Controle 07 — NACLs como Camada Adicional de Defesa

### O que é
Network Access Control Lists funcionam no nível da sub-rede, como um firewall stateless adicional aos Security Groups (que são stateful). Implementar NACLs reforça a defesa em profundidade.

### Como implementar

**NACL para a sub-rede de dados (nenhum tráfego direto da internet):**
```
Regra 100  ALLOW  TCP  10.0.2.0/24  5432   (entrada da camada de app)
Regra 200  DENY   ALL  0.0.0.0/0   ALL    (bloquear todo o resto)

Saída:
Regra 100  ALLOW  TCP  10.0.2.0/24  1024-65535  (respostas efêmeras)
Regra 200  DENY   ALL  0.0.0.0/0   ALL
```

### Criticidade: 🟡 Média (Defense in depth)

---

## Controle 08 — AWS PrivateLink para Serviços AWS

### O que é
O PrivateLink permite que o tráfego entre sua VPC e serviços AWS (S3, DynamoDB, KMS, etc.) **nunca saia para a internet pública** — trafega pela rede interna da AWS.

### Por que é obrigação legal
Sem PrivateLink, dados enviados ao S3 ou KMS atravessam a internet pública mesmo dentro da AWS. Isso pode configurar transmissão internacional não autorizada de dados pessoais — infração ao Art. 33 da LGPD.

### Endpoints recomendados para criar
```bash
# S3 Gateway Endpoint (gratuito — sempre criar)
aws ec2 create-vpc-endpoint \
  --vpc-id vpc-xxxxxxxx \
  --service-name com.amazonaws.sa-east-1.s3 \
  --vpc-endpoint-type Gateway \
  --route-table-ids rtb-xxxxxxxx

# KMS Interface Endpoint (dados criptografados nunca saem da VPC)
aws ec2 create-vpc-endpoint \
  --vpc-id vpc-xxxxxxxx \
  --service-name com.amazonaws.sa-east-1.kms \
  --vpc-endpoint-type Interface \
  --subnet-ids subnet-xxxxxxxx \
  --security-group-ids sg-xxxxxxxx
```

**Endpoints recomendados:**
- `com.amazonaws.sa-east-1.s3` (Gateway — gratuito)
- `com.amazonaws.sa-east-1.kms`
- `com.amazonaws.sa-east-1.secretsmanager`
- `com.amazonaws.sa-east-1.logs`
- `com.amazonaws.sa-east-1.monitoring`

### Evidência para auditoria
- Inventário de VPC Endpoints documentado
- VPC Flow Logs confirmando que tráfego para S3/KMS usa endpoint privado
- Política de endpoint S3 restringindo acesso somente à conta da organização

### Criticidade: 🟡 Média-Alta

---

## Referências

- [LGPD — Transferência Internacional (Art. 33)](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [Resolução BCB 4.893/2021](https://www.bcb.gov.br/estabilidadefinanceira/exibenormativo?tipo=Resolu%C3%A7%C3%A3o%20BCB&numero=4893)
- [AWS VPC Best Practices](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-best-practices.html)
- [AWS PrivateLink Documentation](https://docs.aws.amazon.com/vpc/latest/privatelink/what-is-privatelink.html)

---

*Anterior: [01 — IAM](01-iam-identity-access.md) · Próximo: [03 — Criptografia](03-encryption-data-protection.md)*
