# Modelo de Responsabilidade Compartilhada AWS × Cliente

> Entender este modelo é fundamental para a conformidade com a LGPD: a AWS é **operadora** no sentido da LGPD, e o cliente é o **controlador**. Confundir responsabilidades é a causa raiz de muitas não-conformidades.

---

## O Modelo em Uma Frase

> **A AWS é responsável pela segurança *da* nuvem. O cliente é responsável pela segurança *na* nuvem.**

---

## Tabela de Responsabilidades

| Camada | Responsável | O que inclui | Implicação LGPD |
|---|---|---|---|
| **Infraestrutura física** (datacenters, hardware, fibra) | AWS | Segurança física, controle de acesso ao datacenter, destruição de mídia | AWS responde por isso — evidência: AWS Compliance Reports no Artifact |
| **Hipervisor e virtualização** | AWS | Isolamento entre tenants, patches do hypervisor | AWS responde — cliente não precisa se preocupar |
| **Sistema operacional gerenciado** (RDS, Lambda, ECS Fargate) | AWS | Patches de SO, atualizações de segurança | AWS mantém o SO — cliente cuida da configuração do serviço |
| **Sistema operacional não-gerenciado** (EC2, EC2 em ECS) | **Cliente** | Patches de SO, configurações de segurança, antivírus | **Cliente** deve manter SO atualizado — falha aqui = responsabilidade do cliente perante ANPD |
| **Rede virtual** (VPC, Security Groups, NACLs) | **Cliente** | Configuração de rotas, regras de firewall, segmentação | **Cliente** define quem acessa o quê |
| **Controle de acesso** (IAM, quem pode fazer o quê) | **Cliente** | Políticas IAM, roles, MFA, SCPs | **Cliente** controla — menor privilégio é obrigação da LGPD Art. 46 |
| **Criptografia de dados** (em repouso e em trânsito) | **Cliente** | Habilitar SSE-KMS, configurar TLS, gerenciar CMKs | **Cliente** decide criptografar ou não — a AWS oferece a ferramenta |
| **Dados e aplicação** | **Cliente** | Conteúdo armazenado, código da aplicação, lógica de negócio | **Cliente** é o controlador LGPD — responsável pelo tratamento |
| **Configuração de serviços** (S3 público/privado, RDS acessível externamente) | **Cliente** | Configurações de acesso, políticas de bucket, parâmetros de banco | Erro aqui (ex: S3 público com PII) = violação LGPD de responsabilidade do cliente |

---

## Erros Comuns de Atribuição de Responsabilidade

### ❌ "A AWS cuida da segurança, então estamos conformes com a LGPD"
**Errado.** A AWS cuida da infraestrutura. Se você deixou um bucket S3 público com dados pessoais, a AWS não vai bloquear — isso é sua responsabilidade de configuração.

### ❌ "Usamos RDS gerenciado, então não precisamos nos preocupar com patches"
**Parcialmente errado.** O SO do RDS é gerenciado pela AWS. Mas as configurações (senhas, acesso público, criptografia) são responsabilidade do cliente.

### ❌ "A AWS tem certificação ISO 27001, então nossa empresa também está certificada"
**Errado.** A certificação da AWS cobre a infraestrutura deles. Para certificar sua organização, você precisa demonstrar que os controles do lado do cliente (configurações, processos, pessoas) também estão implementados.

---

## O que a AWS oferece como evidência de conformidade

No **AWS Artifact**, o cliente pode baixar:

| Documento | Uso para LGPD / Auditoria |
|---|---|
| **ISO 27001 Certificate** | Prova que a infraestrutura AWS é certificada |
| **SOC 2 Type II Report** | Controles de segurança, disponibilidade e confidencialidade |
| **PCI DSS Attestation of Compliance** | Para organizações que processam cartões |
| **AWS Data Processing Addendum (DPA)** | **Obrigatório para LGPD Art. 39** — contrato de operador com a AWS |
| **LGPD Whitepaper** | Guia AWS de conformidade com a LGPD brasileira |

```bash
# Acessar AWS Artifact via CLI
aws artifact list-reports \
  --region sa-east-1
```

---

## Implicação Jurídica: AWS como Operadora LGPD

Segundo o Art. 5º, VII da LGPD, **operador** é "a pessoa natural ou jurídica que realiza o tratamento de dados pessoais em nome do controlador."

A AWS é operadora quando:
- Armazena dados pessoais em seus servidores (S3, RDS)
- Processa dados em nome do cliente (Lambda, EMR)
- Mantém logs que contêm dados pessoais (CloudWatch, CloudTrail)

**Obrigação do cliente (controlador):**
- Assinar o AWS DPA (disponível no Artifact)
- Garantir que a AWS utilize os dados apenas para as finalidades contratadas
- Verificar periodicamente se a AWS mantém suas certificações (ISO 27001, SOC 2)

---

*Retornar ao checklist: [LGPD Completo](../checklists/lgpd-completo.md)*
