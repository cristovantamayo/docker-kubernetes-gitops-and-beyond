# Tutorial 06: Módulo `github-oidc` e Esteira CI/CD (ECR + SSM)

## 1. Objetivo deste Bloco
Entender como o Terraform conecta a AWS ao GitHub Actions sem nenhuma chave IAM estática (usando OIDC), sincroniza automaticamente `AWS_ROLE_ARN` e `EC2_INSTANCE_ID` no repositório e permite que um `git push` na `main` entregue a nova versão da `restapi` até a EC2.

## 2. Fluxo Completo (Terraform → GitHub Actions → AWS)

```mermaid
sequenceDiagram
    participant TF as Terraform (local)
    participant GH as GitHub Repo<br/>(Secrets / Variables)
    participant GHA as GitHub Actions<br/>(push na main)
    participant STS as AWS STS (OIDC)
    participant ECR as Amazon ECR
    participant EC2 as EC2 (SSM + Docker)

    TF->>GH: Cria Secret AWS_ROLE_ARN e Variable EC2_INSTANCE_ID
    Note over GHA: Dispara ao alterar dockerization/restapi/**
    GHA->>STS: Solicita credencial temporária via JWT OIDC
    STS-->>GHA: Valida aud + sub (repo + branch main) e emite token
    GHA->>ECR: Login + Buildx (linux/amd64) + Push (:run_id e :latest)
    GHA->>EC2: aws ssm send-command (sudo /opt/restapi/deploy.sh)
    EC2->>ECR: docker compose pull + up -d
```

## 3. Anatomia dos Recursos (`infra/terraform/modules/github-oidc/`)

### A. `versions.tf` no Módulo Filho (Regra Crítica do Terraform)
```hcl
terraform {
  required_providers {
    github = {
      source  = "integrations/github"
      version = ">= 6.13"
    }
  }
}
```
- **Por quê?**: Todo módulo filho que usa um provider fora do namespace oficial `hashicorp/*` (como `integrations/github`) **precisa** declarar `required_providers`. Sem esse arquivo, o Terraform tenta buscar `hashicorp/github` e falha no `terraform init`.

### B. OIDC Provider Condicional (`create_oidc_provider`)
- Cada conta AWS permite apenas **um** OIDC Provider com a URL `https://token.actions.githubusercontent.com`.
- Quando `create_oidc_provider = true`, o módulo cria o recurso `aws_iam_openid_connect_provider.github`.
- Quando `create_oidc_provider = false` (conta já possui o provider ou segundo ambiente `prod`), o bloco `data "aws_iam_openid_connect_provider"` consulta o ARN existente sem conflito.

### C. Trust Policy Estrita (`StringEquals` com IDs Imutáveis)
```json
"Condition": {
  "StringEquals": {
    "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
    "token.actions.githubusercontent.com:sub": "repo:<owner>@<owner_id>/<repo>@<repo_id>:ref:refs/heads/main"
  }
}
```
- **Por que `StringEquals` em vez de `StringLike` com `*`?**: garante que apenas execuções disparadas na branch `main` do seu repositório exato assumam a Role — Pull Requests de forks ou branches de teste são rejeitados pela AWS STS.
- **Por que `@<owner_id>` e `@<repo_id>` via `data.github_user` e `data.github_repository`?**: o GitHub emite o claim `sub` com os IDs numéricos imutáveis do owner e do repositório (proteção contra *owner/repo resurrection attacks*). Consultar `data.github_user.owner` e `data.github_repository.this` no Terraform monta o `sub` automaticamente com o casing e os IDs canônicos, sem hardcode.

### D. Política Inline de Menor Privilégio
1. **`ecr:GetAuthorizationToken`** em `*` (exigência da API AWS para obter o token de login Docker).
2. **Ações de upload/download de camadas** restritas ao ARN exato `module.ecr.repository_arn` (`restapi-dev`).
3. **`ssm:SendCommand`** restrito simultaneamente ao ARN da instância `module.compute.instance_arn` **e** ao documento `arn:aws:ssm:us-east-1::document/AWS-RunShellScript`.

### E. Sincronização Automática no GitHub (`integrations/github`)
- `github_actions_secret.aws_role_arn` grava o ARN da Role como `AWS_ROLE_ARN`.
- `github_actions_variable.ec2_instance_id` grava o ID da EC2 como `EC2_INSTANCE_ID`.
- O provider lê o Fine-Grained PAT da variável de ambiente `GITHUB_TOKEN` (nunca gravado em `.tf` ou `.tfvars`).

## 4. Anatomia do Workflow (`.github/workflows/continuous-deployment.yml`)
- **Filtro `paths`**: dispara apenas quando há alteração em `dockerization/restapi/**` ou no próprio workflow — mudanças em `infra/terraform/**` não disparam rebuild Java desnecessário.
- **Permissões explícitas**: `id-token: write` (gera o JWT OIDC) e `contents: read` (faz checkout).
- **Build único multi-stage**: `docker/build-push-action@v6` compila diretamente `./dockerization/restapi/Dockerfile` com `platforms: linux/amd64` e cache GHA (`cache-from`/`cache-to: type=gha`), eliminando o `mvn package` duplicado no runner.
- **Deploy condicional via SSM**: `if: ${{ vars.EC2_INSTANCE_ID != '' }}` dispara `sudo /opt/restapi/deploy.sh` na EC2 automaticamente após o push no ECR.

## 5. Checklist de Execução (Primeira Vez)
```bash
# 1. Exporte o Fine-Grained PAT (Secrets + Variables: Read & Write no repositório)
export GITHUB_TOKEN="github_pat_..."

# 2. Provisione toda a infra + sincronize Secrets/Variables no GitHub
cd infra/terraform/dev
terraform init
terraform plan
terraform apply

# 3. A partir daqui, o entrypoint do CI/CD é um push em dockerization/restapi/** na branch main
```
