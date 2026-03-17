# Security Groups — Regras Detalhadas

> Documentação de todas as regras de Security Group com justificativa para cada porta liberada.

---

## Princípio Geral

```
ENTRADA: deny-all implícito → allow explícito mínimo
SAÍDA:   allow-all implícito → sobrescrever com regras específicas
         (exceto SG-Data: zero saída)
```

---

## SG-ALB (Load Balancer)

| Direção | Porta | Protocolo | Origem/Destino | Justificativa |
|---|---|---|---|---|
| Entrada | 443 | TCP | 0.0.0.0/0 | HTTPS da internet — único ponto de entrada público |
| Entrada | 80 | TCP | 0.0.0.0/0 | HTTP — apenas para redirect 301 para HTTPS |
| Saída | `app_port` | TCP | SG-App | Encaminhar requisições para a camada de aplicação |

**Nota:** Nunca abrir outras portas de entrada. Health checks do ALB para EC2 usam a mesma `app_port`.

---

## SG-App (Aplicação)

| Direção | Porta | Protocolo | Origem/Destino | Justificativa |
|---|---|---|---|---|
| Entrada | `app_port` | TCP | SG-ALB | Somente do Load Balancer |
| Saída | `db_port` | TCP | SG-Data | Conexão com o banco de dados |
| Saída | 443 | TCP | 0.0.0.0/0 | APIs externas via NAT Gateway (ex: Receita Federal, Serpro) |
| Saída | 53 | UDP | VPC CIDR | DNS interno da VPC |

**Nota:** A saída 443 para `0.0.0.0/0` sai via NAT Gateway — a aplicação **não** recebe conexões da internet diretamente.

---

## SG-Data (Dados Pessoais) ⚠️ Mais Restritivo

| Direção | Porta | Protocolo | Origem/Destino | Justificativa |
|---|---|---|---|---|
| Entrada | `db_port` | TCP | SG-App | Somente da camada de aplicação |
| Saída | *nenhuma* | — | — | Zero saída — dados pessoais não iniciam conexões |

**Por que zero saída?**  
Mesmo que um atacante comprometesse o banco de dados, sem regras de saída ele não consegue estabelecer conexões de saída para exfiltrar dados. Essa restrição é uma camada adicional de contenção.

---

## SG-VPCEndpoints (PrivateLink)

| Direção | Porta | Protocolo | Origem/Destino | Justificativa |
|---|---|---|---|---|
| Entrada | 443 | TCP | SG-App | Requisições para serviços AWS via PrivateLink |

---

## Diagrama de Fluxo de Tráfego

```
Cliente HTTPS
     │
     ▼
[Internet Gateway]
     │
     ▼
┌────────────┐
│  SG-ALB    │  443 ← internet
│            │  8080 → SG-App
└─────┬──────┘
      │ :8080
      ▼
┌────────────┐
│  SG-App    │  :8080 ← SG-ALB
│            │  :5432 → SG-Data
│            │  :443  → internet (via NAT)
└─────┬──────┘
      │ :5432
      ▼
┌────────────┐
│  SG-Data   │  :5432 ← SG-App
│            │  (zero saída)
└────────────┘
```

---

## Verificações de Conformidade

```bash
# Verificar se algum SG permite 0.0.0.0/0 para portas de banco
aws ec2 describe-security-groups \
  --filters "Name=ip-permission.from-port,Values=5432,3306,1433" \
            "Name=ip-permission.cidr,Values=0.0.0.0/0" \
  --query 'SecurityGroups[].{Name:GroupName,Id:GroupId}' \
  --output table

# Resultado esperado: tabela vazia (nenhum SG com banco exposto)

# Verificar regras de saída do SG-Data (deve ser vazio)
aws ec2 describe-security-groups \
  --group-ids "SG_DATA_ID" \
  --query 'SecurityGroups[0].IpPermissionsEgress'
# Resultado esperado: []
```
