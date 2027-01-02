# ADR-006: CI/CD com Amazon ECR, GitHub OIDC de Menor Privilégio e Sincronização via Terraform

- **Status**: Aceito
- **Data**: 2027-01-02
- **Escopo**: `.github/workflows/continuous-deployment.yml`, `infra/terraform/modules/github-oidc/`, `infra/terraform/dev/`
- **Relacionado a**: [ADR-001](./ADR-001-estrutura-modular-infra.md), [ADR-002](./ADR-002-compute-ec2-docker-compose.md)

## Contexto
O workflow anterior (`.github/workflows/continuous-deployment.yml`) autenticava no Docker Hub via credenciais estáticas (`DOCKER_USERNAME` / `DOCKER_ACCESS_TOKEN`), compilava a aplicação Java duas vezes (no runner com `mvn package` e novamente dentro do Dockerfile multi-stage) e encerrava após o `docker push`, sem atualizar a instância na nuvem. Com a adoção do Amazon ECR e da EC2 via Terraform, era necessário eliminar credenciais estáticas, unificar o deploy contínuo e evitar configuração manual de Secrets/Variables no GitHub.

## Decisão
- **Migrar o registry no GitHub Actions de Docker Hub para Amazon ECR** (`restapi-dev` em `us-east-1`), usando `aws-actions/configure-aws-credentials@v4` (OIDC) e `aws-actions/amazon-ecr-login@v2`.
- **Criar o módulo Terraform `infra/terraform/modules/github-oidc/`** para provisionar:
  - OIDC Provider `https://token.actions.githubusercontent.com` (com flag `create_oidc_provider` para reaproveitar provider já existente na conta).
  - IAM Role (`restapi-dev-github-actions-role`) com Trust Policy estrita (`StringEquals` no claim `sub` com IDs imutáveis `repo:<owner>@<owner_id>/<repo>@<repo_id>:ref:refs/heads/main`, resolvidos dinamicamente via `data.github_user` e `data.github_repository`) e política inline de menor privilégio (push restrito ao ARN do ECR `restapi-dev` + `ssm:SendCommand` restrito ao ARN da EC2 e ao documento `AWS-RunShellScript`).
- **Automatizar o vínculo AWS ↔ GitHub via provider `integrations/github ~> 6.13`**: o próprio Terraform cria e mantém atualizados `github_actions_secret` (`AWS_ROLE_ARN`) e `github_actions_variable` (`EC2_INSTANCE_ID`), usando um Fine-Grained PAT passado via `GITHUB_TOKEN`.
- **Otimizar o workflow e desacoplar ciclos de vida**:
  - Remover o build Maven redundante no runner e usar `docker/build-push-action@v6` (`platforms: linux/amd64`, cache `type=gha`, tags `:${{ github.run_id }}` e `:latest`).
  - Adicionar deploy automático via `aws ssm send-command` (`sudo /opt/restapi/deploy.sh`) condicionado a `vars.EC2_INSTANCE_ID != ''`.
  - Manter o ciclo de **infraestrutura** (`terraform apply` eventual) desacoplado do ciclo de **aplicação** (`git push` na `main` filtrado por `paths: dockerization/restapi/**`).

## Justificativa Técnica
- **Eliminação de chaves estáticas (OIDC)**: tokens OIDC têm vida curta (duração do job) e não exigem rotação manual na AWS; a Trust Policy `StringEquals` bloqueia PRs de forks ou outras branches.
- **Menor privilégio ponta a ponta**: a Role do CI/CD não consegue alterar VPC, RDS, Secrets Manager ou IAM — reduzindo o *blast radius* em caso de comprometimento do workflow.
- **Automação 100% IaC**: se a EC2 ou a Role forem recriadas no `terraform apply`, `AWS_ROLE_ARN` e `EC2_INSTANCE_ID` são sincronizados automaticamente no GitHub (e removidos no `terraform destroy`), eliminando copiar/colar manual e drift de configuração.
- **Redução do tempo de build**: eliminar o Maven duplicado + ativar cache GHA do Buildx reaproveita a camada `mvn dependency:go-offline` do Dockerfile multi-stage.

## Alternativas Consideradas
1. **Credenciais IAM estáticas (`AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`) no GitHub Secrets**: maior risco de vazamento e exige rotação manual periódica.
2. **Script pós-apply com GitHub CLI (`gh secret set` / `gh variable set`)**: mantém o state Terraform 100% AWS, porém exige passo manual adicional após cada `terraform apply` e não gerencia limpeza no `destroy`.
3. **Executar `terraform apply` dentro do mesmo workflow de push da aplicação**: mistura permissões administrativas de infra com CI de aplicação, viola menor privilégio e aumenta tempo/risco de cada deploy Java.

## Consequências
- **Positivas**: Deploy contínuo completo (push na `main` → ECR → EC2/RDS) sem SSH, sem chaves AWS estáticas e sem configuração manual no GitHub.
- **Negativas / Trade-offs**: Requer exportar um Fine-Grained PAT (`GITHUB_TOKEN`) no terminal ao rodar `terraform plan`/`apply`/`destroy` em `infra/terraform/dev/`.
