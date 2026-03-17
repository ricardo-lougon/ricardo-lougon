# ✅ Compliance Checklist AWS — LGPD, BCB 4.893, ISO 27001 e NIST CSF

> Checklists de conformidade prontos para uso, com rastreamento de base legal para cada controle.  
> Desenvolvido por um Bacharel em Direito especializado em Segurança de Nuvem AWS.

---

## 🎯 Para Quem é Este Repositório

| Perfil | Como usar |
|---|---|
| **DPO / Encarregado LGPD** | Verificar se a infraestrutura AWS está em conformidade com a LGPD antes de uma auditoria da ANPD |
| **Analista de Compliance** | Instrumento de auditoria com 60+ controles auditáveis e evidências esperadas documentadas |
| **CISO / Security Manager** | Visão consolidada de gaps de conformidade por framework |
| **Auditores externos** | Base de referência para auditoria de ambiente AWS com legislação brasileira |
| **Advogados / Jurídico** | Tradução de obrigações legais em verificações técnicas concretas |

---

## 📁 Estrutura do Repositório

```
compliance-checklist-aws/
│
├── README.md
│
├── checklists/
│   ├── lgpd-completo.md                  # 30 controles LGPD × AWS
│   ├── bcb-4893-financeiro.md            # 20 controles para setor financeiro
│   ├── iso27001-aws-mapping.md           # Mapeamento ISO 27001:2022 → serviços AWS
│   └── cis-benchmark-aws.md             # CIS AWS Foundations Benchmark (nível 1 e 2)
│
├── frameworks/
│   ├── base-legal-glossario.md           # Glossário: o que cada norma exige em linguagem simples
│   └── shared-responsibility-model.md   # Modelo de responsabilidade compartilhada AWS × cliente
│
├── scripts/
│   ├── generate-compliance-report.sh    # Gerar relatório de conformidade via AWS CLI
│   └── check-cis-benchmark.sh           # Verificar controles CIS Benchmark automaticamente
│
└── reports/
    └── template-relatorio-dpo.md        # Template de relatório para o DPO apresentar à diretoria
```

---

## ⚖️ Frameworks Cobertos

| Framework | Controles | Escopo |
|---|---|---|
| **LGPD** (Lei 13.709/2018) | 30 | Proteção de dados pessoais — qualquer organização |
| **Res. BCB 4.893/2021** | 20 | Segurança cibernética — setor financeiro/bancário |
| **ISO 27001:2022** | 15 | Gestão de segurança da informação |
| **CIS AWS Benchmark v1.4** | 20+ | Boas práticas de configuração AWS |

---

## 🚀 Como Usar

### Auditoria rápida (30 minutos)
1. Abra [lgpd-completo.md](checklists/lgpd-completo.md)
2. Execute cada verificação na coluna "Como Verificar"
3. Marque ☑ para conformes e ☒ para não-conformes
4. Calcule o score no sumário ao final
5. Documente gaps para o plano de remediação

### Relatório para a diretoria
Use o [template-relatorio-dpo.md](reports/template-relatorio-dpo.md) para apresentar o resultado de conformidade em linguagem executiva.

### Verificação automatizada
```bash
chmod +x scripts/generate-compliance-report.sh
./scripts/generate-compliance-report.sh --output relatorio-$(date +%Y%m).txt
```

---

## 👤 Autor

**Ricardo Neves Lougon**  
Bacharel em Direito · Especialista AWS Security · Compliance Cloud  
[![LinkedIn](https://img.shields.io/badge/LinkedIn-ricardolougon-0A66C2?style=flat&logo=linkedin)](https://linkedin.com/in/ricardolougon)
[![Playbook](https://img.shields.io/badge/Ver%20também-AWS%20Security%20Playbook%20LGPD-2E4057?style=flat)](https://github.com/ricardolougon/aws-security-playbook-lgpd)
[![IAM](https://img.shields.io/badge/Ver%20também-IAM%20Policies%20Least%20Privilege-2E4057?style=flat)](https://github.com/ricardolougon/iam-policies-least-privilege)

---

*Keywords: LGPD · AWS Compliance · BCB 4.893 · ISO 27001 · CIS Benchmark · GRC · ANPD · DPO · Auditoria · Checklist*
