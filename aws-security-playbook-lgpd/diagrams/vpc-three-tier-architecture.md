# Arquitetura VPC Three-Tier — sa-east-1 (São Paulo)

## Visão Geral

Arquitetura de referência para ambientes AWS com dados pessoais, garantindo residência de dados em território nacional e isolamento de camadas conforme requisitos da LGPD e Res. BCB 4.893/2021.

## Diagrama

```
┌─────────────────────────────────────────────────────────────────────┐
│  AWS Region: sa-east-1 (São Paulo, Brasil)                          │
│                                                                     │
│  ┌────────────────────────────────────────────────────────────┐     │
│  │  VPC: 10.0.0.0/16                                          │     │
│  │                                                            │     │
│  │  ┌──────────────────────────────────────────────────────┐  │     │
│  │  │  Availability Zone A (sa-east-1a)                    │  │     │
│  │  │                                                      │  │     │
│  │  │  ┌────────────────────┐  ┌────────────────────────┐  │  │     │
│  │  │  │ Subnet Pública     │  │ Subnet Pública (AZ-B)  │  │  │     │
│  │  │  │ 10.0.1.0/24        │  │ 10.0.4.0/24            │  │  │     │
│  │  │  │                    │  │                        │  │  │     │
│  │  │  │ [ALB]  [NAT GW]    │  │ [ALB]  [NAT GW]        │  │  │     │
│  │  │  └────────┬───────────┘  └──────────┬─────────────┘  │  │     │
│  │  │           │ (apenas porta 443/8080)  │               │  │     │
│  │  │  ┌────────▼───────────┐  ┌──────────▼─────────────┐  │  │     │
│  │  │  │ Subnet Privada     │  │ Subnet Privada (AZ-B)  │  │  │     │
│  │  │  │ Aplicação          │  │ Aplicação               │  │  │     │
│  │  │  │ 10.0.2.0/24        │  │ 10.0.5.0/24            │  │  │     │
│  │  │  │                    │  │                        │  │  │     │
│  │  │  │ [EC2/ECS/Lambda]   │  │ [EC2/ECS/Lambda]       │  │  │     │
│  │  │  └────────┬───────────┘  └──────────┬─────────────┘  │  │     │
│  │  │           │ (apenas porta 5432/3306) │               │  │     │
│  │  │  ┌────────▼───────────┐  ┌──────────▼─────────────┐  │  │     │
│  │  │  │ Subnet Privada     │  │ Subnet Privada (AZ-B)  │  │  │     │
│  │  │  │ Dados              │  │ Dados                   │  │  │     │
│  │  │  │ 10.0.3.0/24        │  │ 10.0.6.0/24            │  │  │     │
│  │  │  │                    │  │                        │  │  │     │
│  │  │  │ [RDS Primary]      │  │ [RDS Standby]          │  │  │     │
│  │  │  │ [DynamoDB VPC EP]  │  │ [ElastiCache]          │  │  │     │
│  │  │  └────────────────────┘  └────────────────────────┘  │  │     │
│  │  └──────────────────────────────────────────────────────┘  │     │
│  │                                                            │     │
│  │  VPC Endpoints (tráfego nunca sai para internet pública):  │     │
│  │  ├── S3 Gateway Endpoint                                   │     │
│  │  ├── KMS Interface Endpoint                                │     │
│  │  ├── Secrets Manager Interface Endpoint                    │     │
│  │  └── CloudWatch Logs Interface Endpoint                    │     │
│  └────────────────────────────────────────────────────────────┘     │
└─────────────────────────────────────────────────────────────────────┘
```

## Regras de Security Groups

### SG-LoadBalancer (camada pública)
```
INBOUND:
  Porta 443 (HTTPS)  →  0.0.0.0/0         (internet)
  Porta 80  (HTTP)   →  0.0.0.0/0         (redirect para 443)

OUTBOUND:
  Porta 8080         →  SG-Application    (apenas para a camada de app)
```

### SG-Application (camada de aplicação)
```
INBOUND:
  Porta 8080         →  SG-LoadBalancer   (apenas do load balancer)

OUTBOUND:
  Porta 5432 (PG)    →  SG-Database       (apenas para o banco)
  Porta 443 (HTTPS)  →  0.0.0.0/0         (APIs externas via NAT Gateway)
  Porta 443          →  VPC Endpoints     (AWS services via PrivateLink)
```

### SG-Database (camada de dados)
```
INBOUND:
  Porta 5432 (PG)    →  SG-Application   (apenas da camada de app)

OUTBOUND:
  (nenhuma regra de saída)
```

## Justificativa Legal por Decisão de Design

| Decisão | Justificativa Legal |
|---|---|
| Região sa-east-1 exclusivamente | LGPD Art. 33 + Res. BCB 4.893 Art. 4º III — dados pessoais devem permanecer em território nacional |
| RDS em subnet privada sem rota para IGW | LGPD Art. 46 — medidas técnicas para proteger dados de acessos não autorizados |
| VPC Endpoints para S3 e KMS | LGPD Art. 33 — evita que dados pessoais trafeguem pela internet pública mesmo dentro da AWS |
| Multi-AZ para RDS | LGPD Art. 46 — proteção contra "situações acidentais de perda" de dados pessoais |
| VPC Flow Logs em todas as subnets | LGPD Art. 48 + BCB 4.893 Art. 4º VI — rastreabilidade para resposta a incidentes |

## Referências

- [LGPD — Art. 33 e 46](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [Res. BCB 4.893/2021](https://www.bcb.gov.br)
- [AWS VPC Design Best Practices](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-best-practices.html)
