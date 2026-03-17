# 01 — Identidade e Controle de Acesso (IAM)

## Base Legal

| Norma | Dispositivo | Obrigação |
|---|---|---|
| LGPD | Art. 46 | Adotar medidas de segurança para proteger dados pessoais de acessos não autorizados |
| LGPD | Art. 47 | Agentes de tratamento respondem por danos causados por violação de segurança |
| Res. BCB 4.893/2021 | Art. 4º, I | Implementar controles de acesso baseados no princípio do menor privilégio |
| ISO 27001:2022 | Controle 5.15 | Gerenciamento de identidade e acesso |
| ISO 27001:2022 | Controle 5.18 | Direitos de acesso — concessão, revisão e revogação |

---

## Controle 01 — Política de Menor Privilégio (Least Privilege)

### O que é
Cada usuário, role ou serviço deve ter apenas as permissões **estritamente necessárias** para executar sua função — nada além disso.

### Por que é obrigação legal
O Art. 46 da LGPD exige "medidas técnicas e administrativas aptas a proteger os dados pessoais de acessos não autorizados". Permissões excessivas criam vetores de acesso não autorizado — configurando falha de conformidade auditável.

### Como implementar na AWS

**1. Nunca use políticas AdministratorAccess para usuários comuns**
```json
// ❌ ERRADO — nunca faça isso para usuários operacionais
{
  "Effect": "Allow",
  "Action": "*",
  "Resource": "*"
}
```

**2. Crie políticas específicas por função**
```json
// ✅ CORRETO — analista de logs tem acesso somente leitura ao CloudTrail
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "CloudTrailReadOnly",
      "Effect": "Allow",
      "Action": [
        "cloudtrail:GetTrail",
        "cloudtrail:GetTrailStatus",
        "cloudtrail:ListTrails",
        "cloudtrail:LookupEvents",
        "cloudtrail:DescribeTrails"
      ],
      "Resource": "*"
    }
  ]
}
```

**3. Use IAM Access Analyzer para detectar permissões excessivas**
```bash
# Criar analisador para a conta
aws accessanalyzer create-analyzer \
  --analyzer-name "compliance-analyzer" \
  --type ACCOUNT
```

### Evidência para auditoria
- Relatório do IAM Access Analyzer sem findings de acesso excessivo
- Políticas IAM documentadas com justificativa de negócio para cada permissão
- Histórico de revisão periódica de permissões (recomendado: trimestral)

### Criticidade: 🔴 Alta

---

## Controle 02 — Autenticação Multifator (MFA) Obrigatório

### O que é
Exigir um segundo fator de autenticação além da senha para todos os acessos à console AWS.

### Por que é obrigação legal
A Resolução BCB 4.893/2021, Art. 4º, estabelece que instituições financeiras devem implementar "autenticação em múltiplos fatores para acesso aos sistemas de informação". Para organizações não financeiras, o Art. 46 da LGPD exige medidas técnicas adequadas — e MFA é considerado controle mínimo esperado por reguladores.

### Como implementar na AWS

**SCP para exigir MFA em toda a organização (AWS Organizations)**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyWithoutMFA",
      "Effect": "Deny",
      "NotAction": [
        "iam:CreateVirtualMFADevice",
        "iam:EnableMFADevice",
        "iam:GetUser",
        "iam:ListMFADevices",
        "iam:ListVirtualMFADevices",
        "iam:ResyncMFADevice",
        "sts:GetSessionToken"
      ],
      "Resource": "*",
      "Condition": {
        "BoolIfExists": {
          "aws:MultiFactorAuthPresent": "false"
        }
      }
    }
  ]
}
```

### Evidência para auditoria
- Relatório IAM mostrando 100% dos usuários com MFA ativo
- SCP documentada e aplicada a todas as OUs relevantes
- Registro de data de ativação do MFA por usuário

### Criticidade: 🔴 Alta

---

## Controle 03 — Proteção da Conta Root

### O que é
A conta root da AWS tem poder absoluto sobre todos os recursos. Deve ser bloqueada para uso operacional e protegida com máxima segurança.

### Por que é obrigação legal
O Art. 46 da LGPD e o Art. 4º da Res. BCB 4.893/2021 exigem controles sobre acessos privilegiados. A conta root, se comprometida, representa violação total de todos os dados pessoais armazenados na conta — falha catastrófica de conformidade.

### Como implementar na AWS

**Checklist de proteção root:**
- [ ] MFA físico (hardware token) na conta root — nunca MFA virtual
- [ ] Endereço de e-mail da root diferente de qualquer e-mail operacional
- [ ] Credenciais root armazenadas em cofre físico ou gerenciador de senhas corporativo
- [ ] Nenhuma access key criada para a root
- [ ] CloudTrail alertando qualquer uso da root via CloudWatch Alarm

**Alarme CloudWatch para uso da root:**
```json
{
  "source": ["aws.signin"],
  "detail-type": ["AWS Console Sign In via CloudTrail"],
  "detail": {
    "userIdentity": {
      "type": ["Root"]
    }
  }
}
```

### Evidência para auditoria
- AWS Trusted Advisor: zero access keys de root
- Config Rule: `root-account-mfa-enabled` = COMPLIANT
- Config Rule: `root-account-hardware-mfa-enabled` = COMPLIANT

### Criticidade: 🔴 Alta

---

## Controle 04 — RBAC e Segregação de Funções

### O que é
Role-Based Access Control: cada função (Dev, Ops, Audit, Security, DPO) tem um IAM Role com permissões específicas. Nenhum usuário acumula permissões de funções incompatíveis.

### Por que é obrigação legal
A ISO 27001:2022, Controle 5.3, exige "segregação de funções" como medida para reduzir oportunidades de modificação não autorizada ou não intencional. O Art. 46 da LGPD exige medidas organizacionais além das técnicas.

### Como implementar na AWS

**Exemplo de estrutura de roles:**
```
Roles recomendadas:
├── SecurityAuditRole       → Read-only em todos os serviços de segurança
├── DeveloperRole           → Acesso limitado a serviços de desenvolvimento (sem IAM, sem billing)
├── OperationsRole          → EC2, RDS, S3 operacionais — sem permissão de deletar logs
├── DPORole                 → Acesso read-only a Macie, relatórios de conformidade
├── IncidentResponseRole    → Acesso elevado temporário (break-glass) com sessão de 1h
└── AuditRole               → CloudTrail, Config, Security Hub — somente leitura
```

### Evidência para auditoria
- Matriz RACI documentada e versionada no repositório
- Nenhum usuário com permissões de duas roles incompatíveis (ex: Dev + Audit)
- Revisão semestral de atribuição de roles documentada

### Criticidade: 🟡 Média-Alta

---

## Referências

- [AWS IAM Best Practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
- [LGPD — Lei 13.709/2018](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm)
- [Resolução BCB 4.893/2021](https://www.bcb.gov.br/estabilidadefinanceira/exibenormativo?tipo=Resolu%C3%A7%C3%A3o%20BCB&numero=4893)
- [ISO 27001:2022 — Controles Annex A](https://www.iso.org/standard/82875.html)

---

*Próximo: [02 — Segurança de Rede e Residência de Dados (VPC)](02-vpc-network-security.md)*
