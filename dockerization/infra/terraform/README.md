# Infraestrutura AWS (Terraform) — `restapi`

Arquitetura provisionada em `us-east-1`:
- **VPC** dedicada com 2 subnets públicas (EC2) e 2 subnets privadas (RDS).
- **Amazon ECR** com scan on push e lifecycle policy (retém as 5 últimas imagens).
- **Amazon RDS MySQL 8.4** isolado em subnets privadas, criptografado (`gp3`), acessível apenas pelo Security Group da EC2, com senha gerada aleatoriamente e armazenada no **AWS Secrets Manager**.
- **Amazon EC2 (Amazon Linux 2023 + Docker Compose v2)** com EIP, IMDSv2 obrigatório (`hop_limit=2`), EBS criptografado, créditos `standard` (sem cobrança surpresa de CPU surplus) e acesso sem SSH via **AWS SSM Session Manager**.

## Pré-requisitos
- Terraform `>= 1.17.0`
- AWS CLI configurado (`aws configure` ou `aws login`)
- Docker local (para build e push da imagem em `dockerization/restapi`)

## Passo a Passo de Implantação (`dev`)

### 1. Provisionar infraestrutura (AWS + Secrets/Variables do GitHub Actions)
Exporte um Fine-Grained PAT do GitHub (escopo restrito ao repositório, permissões `Secrets: Read & Write` e `Variables: Read & Write`):
```bash
export GITHUB_TOKEN="github_pat_..."

cd infra/terraform/dev
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

### 2. Build e Push da imagem Docker para o ECR
A partir da raiz `dockerization/`:
```bash
export AWS_PROFILE="tf014-admin"
AWS_REGION="us-east-1"
ECR_URL=$(terraform -chdir=infra/terraform/dev output -raw ecr_repository_url)
ECR_REGISTRY="${ECR_URL%%/*}"

aws ecr get-login-password --region "$AWS_REGION" \
  | docker login --username AWS --password-stdin "$ECR_REGISTRY"

docker build --platform linux/amd64 -t "${ECR_URL}:latest" ./restapi
docker push "${ECR_URL}:latest"
```

### 3. Implantar / Atualizar o container na EC2 (sem SSH)
```bash
INSTANCE_ID=$(terraform -chdir=infra/terraform/dev output -raw ec2_instance_id)

aws ssm send-command \
  --profile tf014-admin \
  --region us-east-1 \
  --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["sudo /opt/restapi/deploy.sh"]'
```

### 4. Validar aplicação e logs
```bash
# URL do Swagger UI
terraform -chdir=infra/terraform/dev output -raw swagger_ui_url

# Abrir shell na EC2 via SSM (opcional)
aws ssm start-session --profile tf014-admin --region us-east-1 --target "$INSTANCE_ID"
# Dentro da EC2:
# docker compose -f /opt/restapi/docker-compose.aws.yaml logs -f
```

### 5. Destruir ambiente `dev`
```bash
terraform -chdir=infra/terraform/dev destroy
```
