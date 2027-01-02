# Tutorial 02: Módulo `network` (VPC, Subnets e Security Groups)

## 1. Objetivo deste Bloco
Entender como a rede isola o banco de dados da internet pública enquanto permite que a EC2 receba requisições HTTP na porta `8080` e converse com o RDS na porta `3306`.

## 2. Topologia de Rede Provisionada

```mermaid
flowchart TD
    INET(("Internet"))
    IGW["Internet Gateway (IGW)"]

    subgraph VPC["VPC 10.0.0.0/16"]
        subgraph PUB["Subnets Públicas (Rota 0.0.0.0/0 -> IGW)"]
            PUB1["Public 1 (us-east-1a)<br/>10.0.1.0/24"]
            PUB2["Public 2 (us-east-1b)<br/>10.0.2.0/24"]
            EC2["EC2 restapi<br/>SG: ec2-sg (:8080 in)"]
        end

        subgraph PRIV["Subnets Privadas (Sem rota de internet)"]
            PRIV1["Private 1 (us-east-1a)<br/>10.0.11.0/24"]
            PRIV2["Private 2 (us-east-1b)<br/>10.0.12.0/24"]
            RDS["RDS MySQL 8.4<br/>SG: rds-sg (:3306 apenas de ec2-sg)"]
        end
    end

    INET <--> IGW
    IGW <--> PUB1
    PUB1 --- EC2
    EC2 -- "TCP 3306 (tráfego interno VPC)" --> RDS
    PRIV1 --- RDS
```

## 3. Anatomia dos Recursos (`infra/terraform/modules/network/main.tf`)

### A. VPC com DNS habilitado
- `enable_dns_support = true` e `enable_dns_hostnames = true` são **obrigatórios** para que o endpoint DNS do RDS (ex.: `restapi-dev-mysql.xxxx.us-east-1.rds.amazonaws.com`) resolva para o IP privado interno da VPC.

### B. 2 Subnets Públicas + 2 Subnets Privadas
- O Amazon RDS exige um **DB Subnet Group** cobrindo no mínimo **2 Availability Zones** distintas, mesmo quando `multi_az = false`.
- `map_public_ip_on_launch = true` existe apenas nas públicas; nas privadas é `false`.

### C. Route Tables (Pública vs. Privada)
- **Public Route Table**: rota `0.0.0.0/0 -> aws_internet_gateway.this.id`.
- **Private Route Table**: contém apenas a rota implícita `local` (`10.0.0.0/16`). Sem NAT Gateway, o RDS fica totalmente isolado da internet a custo zero.

### D. Security Groups com Regras Separadas
Em vez de usar blocos inline `ingress {}` dentro de `aws_security_group`, usamos `aws_vpc_security_group_ingress_rule` e `aws_vpc_security_group_egress_rule`:
- **Por quê?**: Padrão recomendado no provider AWS v5/v6; permite adicionar/remover regras granulares (como `for_each = toset(var.allowed_app_cidrs)`) sem recriar o Security Group nem gerar conflito de regras.
- **Regra SG-to-SG no RDS**:
  ```hcl
  referenced_security_group_id = aws_security_group.ec2.id
  ```
  O firewall do RDS confia na **identidade do Security Group** da EC2, não em um IP fixo. Se a EC2 for substituída, o acesso ao MySQL continua funcionando automaticamente.
- **SSH desligado por padrão**: `allowed_ssh_cidrs = []` faz com que o `for_each` crie **zero** regras para a porta `22`.

## 4. Saídas Exportadas (`outputs.tf`)
- `public_subnet_ids` e `ec2_security_group_id` → consumidos pelo módulo `compute`.
- `private_subnet_ids` e `rds_security_group_id` → consumidos pelo módulo `rds`.
