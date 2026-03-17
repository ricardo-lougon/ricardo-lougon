# Decisões de Design — Justificativa Técnica e Legal

> Este documento explica **por que** cada decisão de arquitetura foi tomada.  
> Para arquitetos, engenheiros, DPOs e auditores entenderem a razão de cada escolha.

---

## 1. Região sa-east-1 Exclusivamente

### Decisão
Toda a infraestrutura é provisionada em `sa-east-1` (São Paulo). O Terraform valida isso na definição da variável e rejeita qualquer outra região.

### Justificativa técnica
Latência mínima para usuários brasileiros. Conformidade com AWS Shared Responsibility Model.

### Justificativa legal
- **LGPD Art. 33:** A transferência internacional de dados pessoais só é permitida com garantias adequadas. Usar regiões fora do Brasil (us-east-1, eu-west-1) sem as salvaguardas do Art. 33 é infração direta.
- **Res. BCB 4.893/2021 Art. 4º, III:** Para instituições financeiras, é **explicitamente obrigatório** que os dados de clientes permaneçam em território nacional.

### Como verificar
```bash
aws ec2 describe-regions --query 'Regions[?RegionName==`sa-east-1`]'
# Confirmar que nenhum recurso com dados pessoais existe em outras regiões:
aws config list-discovered-resources --resource-type AWS::EC2::Instance --region us-east-1
```

---

## 2. Dados Pessoais Somente em Subnets Privadas (Sem Rota para Internet)

### Decisão
As subnets da camada de dados (`10.0.3.0/24` e `10.0.6.0/24`) têm route tables **sem** rota `0.0.0.0/0` — nem para Internet Gateway, nem para NAT Gateway.

### Justificativa técnica
Elimina completamente qualquer caminho de rede para que dados pessoais sejam transmitidos para a internet, mesmo que a aplicação seja comprometida.

### Justificativa legal
- **LGPD Art. 46:** "Medidas técnicas e administrativas aptas a proteger os dados pessoais de acessos não autorizados." Um banco de dados com rota para a internet é, por definição, mais exposto a acesso não autorizado.
- **Evidência para ANPD:** Em caso de incidente, a arquitetura de rede é a primeira evidência de que medidas técnicas adequadas foram adotadas.

### Por que não usar NAT Gateway para a camada de dados?
O NAT Gateway permite **saída** para a internet. Mesmo que não haja tráfego de entrada, um atacante com acesso à camada de dados poderia exfiltrar dados pessoais via conexões de saída. A ausência completa de rota elimina esse vetor.

---

## 3. VPC Endpoints (PrivateLink) para Serviços AWS

### Decisão
Endpoints criados para: S3 (Gateway), KMS, Secrets Manager, CloudWatch Logs, SSM.

### Justificativa técnica
Sem endpoints, o tráfego entre a VPC e serviços AWS (ex: `s3.amazonaws.com`) usa a internet pública — mesmo que origem e destino sejam ambos AWS. O PrivateLink mantém o tráfego na backbone privada da AWS.

### Justificativa legal
- **LGPD Art. 33:** Sem endpoint S3, dados pessoais enviados ao S3 tecnicamente "saem" para a internet pública antes de chegar ao destino. Isso pode ser interpretado como transmissão sem garantias adequadas.
- **BCB 4.893 Art. 4º, IV:** Criptografia em trânsito: o endpoint KMS garante que operações de criptografia/decriptografia nunca exponham material de chave fora da rede privada.

### Custo
O endpoint S3 Gateway é **gratuito**. Os Interface Endpoints têm custo por hora e por GB — mas são indispensáveis para KMS e Secrets Manager em ambientes com dados pessoais.

---

## 4. Multi-AZ para RDS

### Decisão
Instâncias RDS com dados pessoais devem usar Multi-AZ, com standby em `sa-east-1b`.

### Justificativa técnica
RPO próximo de zero. RTO de 1-2 minutos para failover automático.

### Justificativa legal
- **LGPD Art. 46:** Proteção contra "situações acidentais de destruição, perda, alteração" de dados pessoais. Dados em instância single-AZ que falha sem backup recente = possível notificação à ANPD.
- **BCB 4.893 Art. 4º, V:** Plano de continuidade de negócios — Multi-AZ é componente do PCN para IFs.

---

## 5. VPC Flow Logs em Toda a VPC (Tráfego ALL)

### Decisão
Flow Logs capturando `ALL` (ACCEPT + REJECT) em todas as subnets, retidos por mínimo 1 ano online.

### Justificativa técnica
Logs de tráfego REJECT revelam tentativas de reconhecimento e varredura que não são visíveis nos logs de aplicação.

### Justificativa legal
- **LGPD Art. 48:** Para cumprir o dever de notificação à ANPD em 72h com informações precisas (vetor do ataque, período de exposição, dados afetados), os Flow Logs são a principal fonte de evidência técnica.
- **BCB 4.893 Art. 4º, VI:** Registros de incidentes por mínimo 5 anos.
- **Marco Civil Art. 13:** Provedores de conexão devem manter registros de conexão por 1 ano.

---

## 6. Security Groups: Cadeia de Confiança Unidirecional

### Decisão
Cada camada só aceita tráfego da camada imediatamente anterior, referenciando o SG da origem (não CIDRs).

```
Internet → ALB (SG referência por 0.0.0.0/0 porta 443)
ALB → App (SG referência por sg_alb_id)
App → Data (SG referência por sg_app_id)
Data → NENHUMA saída
```

### Justificativa técnica
Referenciar SGs em vez de CIDRs é mais robusto: funciona mesmo que os CIDRs das subnets mudem, e é dinâmico (novas instâncias no SG automaticamente ganham o acesso correto).

### Justificativa legal
- **LGPD Art. 46 + ISO 27001:2022 Controle 8.20:** Controles de acesso à rede implementados tecnicamente, não apenas descritos em política.

---

## 7. NAT Gateway em Alta Disponibilidade (Um por AZ)

### Decisão
Um NAT Gateway por AZ em vez de um único NAT Gateway compartilhado.

### Justificativa técnica
Se o NAT Gateway de uma AZ falhar, a aplicação naquela AZ perde acesso à internet. Com um por AZ, cada AZ é independente.

### Custo vs. Conformidade
Para ambientes de produção com dados pessoais, a disponibilidade é componente de conformidade (LGPD Art. 46 — proteção contra perda). O custo adicional de um segundo NAT Gateway é justificado.

---

## 8. SSM Session Manager em Vez de Bastion Host

### Decisão
VPC Endpoints para SSM habilitados. Bastion host não recomendado. Porta 22 não exposta em nenhuma subnet.

### Justificativa técnica
Session Manager audita toda sessão no CloudTrail, sem necessidade de gerenciar chaves SSH, sem porta 22 exposta, com controle de acesso via IAM.

### Justificativa legal
- **LGPD Art. 46 + BCB 4.893 Art. 4º, I:** Menor privilégio e auditabilidade de acessos administrativos. Cada sessão SSM gera evento no CloudTrail com: quem, quando, de qual IP, em qual instância.
