# Tutorial 03: Módulo `ecr` (Amazon Elastic Container Registry)

## 1. Objetivo deste Bloco
Entender como a imagem Docker construída a partir de `restapi/Dockerfile` é armazenada de forma privada na AWS, verificada contra vulnerabilidades e limpa automaticamente para não gerar custos acumulados.

## 2. Fluxo da Imagem Docker

```mermaid
flowchart LR
    DEV["Máquina Local / CI<br/>docker build ./restapi"]
    ECR["Amazon ECR<br/>restapi-dev"]
    SCAN["Scan on Push<br/>(CVEs na imagem)"]
    LIFE["Lifecycle Policy<br/>(Mantém últimas 5)"]
    EC2["EC2 (IAM ReadOnly)<br/>docker compose pull"]

    DEV -- "docker push" --> ECR
    ECR --> SCAN
    ECR --> LIFE
    ECR -- "pull autenticado" --> EC2
```

## 3. Anatomia dos Recursos (`infra/terraform/modules/ecr/main.tf`)

### A. `aws_ecr_repository.this`
- `image_tag_mutability = "MUTABLE"` (em `dev`): permite sobrescrever a tag `latest` a cada novo push. Em `prod`, altere para `"IMMUTABLE"` e use tags por SHA de commit Git (ex.: `a1b2c3d`) para garantir rollback determinístico.
- `image_scanning_configuration { scan_on_push = true }`: dispara varredura básica de vulnerabilidades (CVEs) nos pacotes Alpine/JRE assim que a imagem chega ao registry.
- `encryption_configuration { encryption_type = "AES256" }`: criptografia em repouso gerenciada pela AWS sem custo adicional de KMS.
- `force_delete = true` (em `dev`): permite que `terraform destroy` apague o repositório mesmo que contenha imagens (em `prod`, use `false`).

### B. `aws_ecr_lifecycle_policy.this`
```json
{
  "countType": "imageCountMoreThan",
  "countNumber": 5
}
```
- **Por quê?**: Cada push de imagem Spring Boot (~200–300 MB) acumula armazenamento cobrado por GB/mês. Com retenção de 5 imagens, o espaço consumido permanece baixo e previsível (~1 GB).

## 4. Comandos de Build e Push (a partir de `dockerization/`)
```bash
ECR_URL=$(terraform -chdir=infra/terraform/dev output -raw ecr_repository_url)
ECR_REGISTRY="${ECR_URL%%/*}"

# 1. Autentica o Docker CLI no ECR (token válido por 12h)
aws ecr get-login-password --region us-east-1 \
  | docker login --username AWS --password-stdin "$ECR_REGISTRY"

# 2. Build forçando x86_64 (compatível com EC2 AL2023 x86_64)
docker build --platform linux/amd64 -t "${ECR_URL}:latest" ./restapi

# 3. Envia imagem para a AWS
docker push "${ECR_URL}:latest"
```
