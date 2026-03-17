# 🔐 AWS Security Playbook — Conformidade com a Legislação Brasileira

> **Playbook técnico-jurídico** que traduz obrigações legais brasileiras em controles técnicos auditáveis na AWS.  
> Desenvolvido por um Bacharel em Direito especializado em Segurança de Nuvem AWS.

---

## 📌 O Problema que este Playbook Resolve

Organizações que operam na nuvem AWS enfrentam uma **lacuna crítica**: as equipes jurídicas entendem a lei, mas não sabem o que configurar na AWS. As equipes técnicas sabem configurar a AWS, mas não entendem as implicações legais de cada escolha.

Este playbook **elimina essa lacuna** mapeando cada obrigação legal diretamente ao controle técnico correspondente na AWS.

---

## ⚖️ Base Legal Coberta

| Norma | Escopo | Controles Mapeados |
|---|---|---|
| **LGPD** (Lei 13.709/2018) | Proteção de dados pessoais | 12 controles |
| **Res. BCB 4.893/2021** | Segurança cibernética — setor financeiro | 6 controles |
| **Marco Civil da Internet** (Lei 12.965/2014) | Logs e rastreabilidade | 3 controles |
| **ISO 27001:2022** | Gestão de segurança da informação | 3 controles |
| **NIST CSF 2.0** | Framework de cibersegurança | 2 controles |

**Total: 26 controles auditáveis com rastreamento de base legal.**

---

## 📁 Estrutura do Repositório

```
aws-security-playbook-lgpd/
│
├── README.md                          # Este arquivo
│
├── docs/
│   ├── 01-iam-identity-access.md      # Identidade e controle de acesso
│   ├── 02-vpc-network-security.md     # Segurança de rede e residência de dados
│   ├── 03-encryption-data-protection.md  # Criptografia e proteção de dados
│   ├── 04-logging-traceability.md     # Logs e rastreabilidade
│   └── 05-incident-response.md        # Resposta a incidentes e notificação ANPD
│
├── policies/
│   ├── iam-least-privilege-example.json     # Política IAM de menor privilégio
│   ├── scp-deny-regions.json                # SCP: bloquear regiões fora do Brasil
│   ├── scp-require-mfa.json                 # SCP: exigir MFA em todas as contas
│   └── s3-bucket-policy-data-residency.json # Política S3 com residência de dados
│
├── checklists/
│   └── lgpd-aws-26-controles.md       # Checklist completo LGPD × AWS
│
└── diagrams/
    └── vpc-three-tier-architecture.md # Arquitetura VPC three-tier documentada
```

---

## 🚀 Como Usar Este Playbook

### Para equipes jurídicas / DPOs
1. Consulte o [Checklist LGPD × AWS](checklists/lgpd-aws-26-controles.md) para verificar conformidade
2. Use os documentos em `docs/` para entender o que cada controle técnico significa legalmente
3. Identifique gaps na sua organização usando a coluna "Base Legal" de cada controle

### Para equipes técnicas / DevOps / Cloud Engineers
1. Use as políticas em `policies/` como ponto de partida para implementação
2. Consulte os documentos em `docs/` para entender **por que** cada configuração é necessária
3. Adapte os controles ao seu ambiente antes de aplicar em produção

### Para auditores / gestores de risco
1. Use o [Checklist de 26 Controles](checklists/lgpd-aws-26-controles.md) como instrumento de auditoria
2. Cada controle possui: descrição técnica, base legal, evidência esperada e criticidade

---

## ⚠️ Aviso Legal

Este playbook é um material educacional e de referência. **Não constitui assessoria jurídica.** Cada organização deve avaliar sua situação específica com profissionais habilitados antes de implementar os controles descritos.

As políticas IAM/SCP fornecidas são **exemplos** — devem ser revisadas e adaptadas ao contexto de cada ambiente antes de serem aplicadas em produção.

---

## 👤 Autor

**Ricardo Neves Lougon**  
Bacharel em Direito · Especialista AWS Security · Compliance Cloud  
[![LinkedIn](https://img.shields.io/badge/LinkedIn-ricardolougon-0A66C2?style=flat&logo=linkedin)](https://www.linkedin.com/in/ricardo-lougon-738426287/))

---

*Keywords: LGPD · AWS Security · IAM · Compliance · GRC · BCB 4.893 · ISO 27001 · NIST CSF · CloudTrail · Security Hub · Data Residency · Zero Trust*
