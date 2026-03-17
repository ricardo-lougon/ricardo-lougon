# 🏗️ VPC Three-Tier Architecture — sa-east-1 (São Paulo, Brasil)

> Arquitetura de referência para ambientes AWS com dados pessoais, projetada para conformidade com a **LGPD**, **Res. BCB 4.893/2021** e **ISO 27001:2022**.  
> Toda decisão de design possui justificativa legal documentada.

---

## ⚖️ Por Que Arquitetura de Rede é Obrigação Legal

| Norma | Dispositivo | Exigência |
|---|---|---|
| **LGPD** | Art. 46 | Medidas técnicas para proteger dados de acessos não autorizados |
| **LGPD** | Art. 33 | Dados pessoais não podem ser transferidos internacionalmente sem garantias |
| **Res. BCB 4.893/2021** | Art. 4º, III | Dados de clientes de IF devem permanecer em território nacional |
| **NIST CSF 2.0** | PR.AC-5 | Proteção de integridade de rede e segmentação |
| **ISO 27001:2022** | Controle 8.20 | Segurança de redes — proteger e gerenciar |

---

## 🗺️ Visão Geral da Arquitetura

```
┌─────────────────────────────────────────────────────────────────────────┐
│  AWS Region: sa-east-1 (São Paulo, Brasil)                              │
│  ⚖️  LGPD Art. 33 + BCB 4.893 Art. 4º III — residência de dados        │
│                                                                         │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │  VPC: 10.0.0.0/16                                                 │  │
│  │                                                                   │  │
│  │         AZ-A (sa-east-1a)           AZ-B (sa-east-1b)            │  │
│  │  ┌─────────────────────┐   ┌─────────────────────────┐           │  │
│  │  │  🌐 PÚBLICA          │   │  🌐 PÚBLICA              │           │  │
│  │  │  10.0.1.0/24         │   │  10.0.4.0/24             │           │  │
│  │  │  [ALB] [NAT GW]      │   │  [ALB] [NAT GW]          │           │  │
│  │  └──────────┬──────────┘   └──────────┬──────────────┘           │  │
│  │             │ porta 443/8080           │                          │  │
│  │  ┌──────────▼──────────┐   ┌──────────▼──────────────┐           │  │
│  │  │  🔒 PRIVADA — APP    │   │  🔒 PRIVADA — APP        │           │  │
│  │  │  10.0.2.0/24         │   │  10.0.5.0/24             │           │  │
│  │  │  [EC2/ECS/Lambda]    │   │  [EC2/ECS/Lambda]        │           │  │
│  │  └──────────┬──────────┘   └──────────┬──────────────┘           │  │
│  │             │ porta 5432/3306          │                          │  │
│  │  ┌──────────▼──────────┐   ┌──────────▼──────────────┐           │  │
│  │  │  🔐 PRIVADA — DADOS  │   │  🔐 PRIVADA — DADOS      │           │  │
│  │  │  10.0.3.0/24         │   │  10.0.6.0/24             │           │  │
│  │  │  [RDS Primary]       │   │  [RDS Standby Multi-AZ]  │           │  │
│  │  │  [DynamoDB EP]       │   │  [ElastiCache]           │           │  │
│  │  └─────────────────────┘   └─────────────────────────┘           │  │
│  │                                                                   │  │
│  │  VPC Endpoints (tráfego AWS nunca sai para a internet):           │  │
│  │  ├── S3 Gateway   ├── KMS Interface   ├── Secrets Manager         │  │
│  │  └── CloudWatch Logs                                              │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## 📁 Estrutura do Repositório

```
vpc-three-tier-sa-east-1/
│
├── README.md
│
├── docs/
│   ├── decisoes-de-design.md        # Por que cada decisão foi tomada (legal + técnico)
│   ├── security-groups.md           # Regras detalhadas de todos os Security Groups
│   ├── nacls.md                     # Network ACLs por camada
│   └── vpc-endpoints.md             # PrivateLink: quais endpoints criar e por quê
│
├── terraform/
│   ├── main.tf                      # Recursos principais: VPC, subnets, IGW, NAT
│   ├── variables.tf                 # Variáveis configuráveis
│   ├── security-groups.tf           # Todos os Security Groups
│   ├── nacls.tf                     # Network ACLs
│   ├── vpc-endpoints.tf             # VPC Endpoints (PrivateLink)
│   ├── outputs.tf                   # Outputs para uso em outros módulos
│   └── flow-logs.tf                 # VPC Flow Logs (obrigatório LGPD Art. 48)
│
├── cloudformation/
│   └── vpc-three-tier.yaml          # Alternativa CloudFormation
│
├── diagrams/
│   ├── arquitetura-completa.md      # Diagrama ASCII detalhado
│   └── fluxo-de-dados.md           # Como os dados pessoais fluem pela arquitetura
│
└── scripts/
    ├── validate-architecture.sh     # Validar se a arquitetura está conforme
    └── test-connectivity.sh         # Testar conectividade entre camadas
```

---

## ⚡ Deploy Rápido com Terraform

```bash
git clone https://github.com/ricardolougon/vpc-three-tier-sa-east-1
cd vpc-three-tier-sa-east-1/terraform

# Configurar variáveis
cp terraform.tfvars.example terraform.tfvars
# Editar terraform.tfvars com seus valores

# Deploy
terraform init
terraform plan
terraform apply
```

**Pré-requisitos:**
- Terraform >= 1.5
- AWS CLI configurado com permissões adequadas
- AWS Organizations com SCP de região ativa (recomendado)

---

## 🔑 Decisões de Design Críticas

| Decisão | Justificativa Técnica | Justificativa Legal |
|---|---|---|
| Região sa-east-1 exclusivamente | Latência mínima para usuários BR | LGPD Art. 33 + BCB 4.893 Art. 4º III |
| RDS em subnet privada sem rota IGW | Elimina vetor de ataque direto | LGPD Art. 46 — proteção de acesso |
| Multi-AZ obrigatório para RDS | RPO/RTO adequados | LGPD Art. 46 — proteção contra perda acidental |
| VPC Endpoints para serviços AWS | Tráfego interno não exposto | LGPD Art. 33 — sem transferência internacional |
| Flow Logs em todas as subnets | Rastreabilidade completa | LGPD Art. 48 + BCB 4.893 Art. 4º VI |
| NAT Gateway em subnet pública | App acessa internet, não é acessada | Segmentação e menor privilégio de rede |

---

## 👤 Autor

**Ricardo Neves Lougon**  
Bacharel em Direito · Especialista AWS Security · Compliance Cloud  
[![LinkedIn](https://img.shields.io/badge/LinkedIn-ricardolougon-0A66C2?style=flat&logo=linkedin)](https://www.linkedin.com/in/ricardo-lougon-738426287/)
[![Playbook](https://img.shields.io/badge/Ver%20também-AWS%20Security%20Playbook%20LGPD-2E4057?style=flat)](https://github.com/ricardo-lougon/AWS-Certified-Cloud-Practitioner/blob/main/aws-security-playbook-lgpd/README.md)

---

*Keywords: AWS VPC · Three-Tier Architecture · LGPD · sa-east-1 · Residência de Dados · Security Groups · NACLs · PrivateLink · Terraform · Compliance · BCB 4.893*
