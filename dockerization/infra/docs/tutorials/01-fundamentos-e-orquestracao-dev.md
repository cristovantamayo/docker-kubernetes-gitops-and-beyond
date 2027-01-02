# Tutorial 01: Fundamentos e Orquestração do Ambiente `dev`

## 1. Objetivo deste Bloco
Entender como o Terraform monta a infraestrutura inteira a partir do diretório `infra/terraform/dev/`, como os 4 módulos trocam dados entre si e qual o papel exato de cada arquivo `.tf`.

## 2. Mapa de Arquivos (`infra/terraform/dev/`)

| Arquivo | Papel Cognitivo | O que contém |
| :--- | :--- | :--- |
| `versions.tf` | **Contrato de Ferramentas** | Versão mínima do Terraform (`>= 1.17.0`), providers (`aws ~> 6.75`, `random ~> 3.7`, `github ~> 6.13`) e configuração de backend de state. |
| `providers.tf` | **Conexão com a AWS** | Região de deploy (`us-east-1`) e `default_tags` aplicadas automaticamente em **todos** os recursos. |
| `variables.tf` | **Parâmetros de Entrada** | Tudo que muda entre ambientes (CIDRs, tipo de EC2/RDS, porta, tag da imagem). |
| `terraform.tfvars.example` | **Modelo de Valores** | Exemplo seguro para copiar para `terraform.tfvars` (que é ignorado no Git). |
| `main.tf` | **Orquestrador** | Instancia e conecta os módulos `network`, `ecr`, `rds` e `compute`. |
| `outputs.tf` | **Painel de Saída** | Expõe URLs, IP público, endpoint do RDS e comandos prontos de SSM/deploy após o `apply`. |

## 3. Grafo de Dependências entre Módulos

O Terraform constrói automaticamente um grafo (DAG) observando quais `outputs` de um módulo são passados como `inputs` de outro:

```mermaid
flowchart LR
    NET["1. module.network<br/>VPC, Subnets, SGs"]
    ECR["1. module.ecr<br/>Repositório Docker"]
    RDS["2. module.rds<br/>MySQL 8.4 + Secrets Manager"]
    EC2["3. module.compute<br/>EC2 + IAM + Docker Compose"]
    OIDC["4. module.github_oidc<br/>OIDC Role + GitHub Secrets/Vars"]

    NET -- "private_subnet_ids<br/>rds_security_group_id" --> RDS
    NET -- "public_subnet_ids[0]<br/>ec2_security_group_id" --> EC2
    ECR -- "repository_url" --> EC2
    RDS -- "db_secret_arn" --> EC2
    ECR -- "repository_arn" --> OIDC
    EC2 -- "instance_arn<br/>instance_id" --> OIDC
```

### Ordem real de execução gerada pelo Terraform
1. **`network` e `ecr` rodam em paralelo** — nenhum depende do outro.
2. **`rds` espera `network`** — precisa das subnets privadas e do `rds_security_group_id`.
3. **`compute` espera `network`, `ecr` e `rds`** — precisa da subnet pública, do `ec2_security_group_id`, da URL do ECR e do ARN do segredo no Secrets Manager (para criar a política IAM restrita e injetar no `user_data`).

## 4. Por que `default_tags` em `providers.tf`?
```hcl
default_tags {
  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
```
- Evita repetir blocos `tags = {}` em dezenas de recursos.
- Permite filtrar custos no **AWS Cost Explorer** por `Project=restapi` e `Environment=dev`.
- Facilita identificar na console AWS o que foi criado por IaC (`ManagedBy=Terraform`) vs. manualmente.

## 5. Ciclo de Vida no Terminal
```bash
cd infra/terraform/dev
cp terraform.tfvars.example terraform.tfvars
terraform init       # Baixa providers (aws, random) e inicializa módulos locais
terraform validate   # Valida sintaxe e ligações entre inputs/outputs
terraform plan       # Mostra o diff exato (nada é criado ainda)
terraform apply      # Cria os recursos na ordem do grafo acima
terraform output     # Reexibe URLs e comandos SSM a qualquer momento
```
