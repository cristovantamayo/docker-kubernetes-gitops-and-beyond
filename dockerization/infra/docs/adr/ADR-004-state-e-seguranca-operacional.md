# ADR-004: Gestão de State Local com Trilha para S3 e Segurança Operacional

- **Status**: Aceito
- **Data**: 2027-01-01
- **Escopo**: `infra/terraform/dev/versions.tf`, `infra/terraform/.gitignore` e políticas IAM

## Contexto
O Terraform armazena o mapeamento entre recursos declarados e recursos reais na AWS no arquivo `terraform.tfstate`. Em abordagens tradicionais, senhas geradas por `resource "random_password"` acabam gravadas em texto claro no state. Além disso, em uma PoC individual, exigir um bucket S3 pré-provisionado adiciona fricção de bootstrap.

## Decisão
- Usar **Terraform `>= 1.17.0`**, **`hashicorp/aws ~> 6.75`** e **`hashicorp/random ~> 3.7`**, habilitando `ephemeral "random_password"` + argumentos write-only (`password_wo` / `secret_string_wo`) para que a senha do RDS **nunca seja gravada no `terraform.tfstate`**.
- Iniciar o ambiente `dev` com **state local**, mantendo o bloco `backend "s3"` já documentado e comentado em `dev/versions.tf` (usando `use_lockfile = true` nativo do S3).
- Proteger o repositório Git com `infra/terraform/.gitignore` ignorando `*.tfstate*`, `.terraform/`, `*.tfplan` e `*.tfvars` (mantendo `terraform.tfvars.example` e `.terraform.lock.hcl` versionáveis).
- Aplicar **menor privilégio** na IAM Role da EC2: política gerenciada apenas onde necessário (`AmazonSSMManagedInstanceCore`, `AmazonEC2ContainerRegistryReadOnly`) e política inline restrita ao ARN único do segredo do RDS.

## Justificativa Técnica
- **Onboarding imediato**: `terraform init && terraform apply` funciona de primeira sem script de bootstrap separado para S3.
- **Migração sem dor**: Quando o projeto passar a ter equipe ou CI/CD, basta criar o bucket S3, descomentar o bloco `backend "s3"` e rodar `terraform init -migrate-state`.
- **Reprodutibilidade de providers**: Permitir o versionamento do `.terraform.lock.hcl` (não ignorado no `.gitignore`) garante que todos os desenvolvedores/pipelines usem exatamente as mesmas versões e hashes dos providers `aws` e `random`.
- **Redução de superfície IAM**: Se o container `restapi` ou a EC2 forem comprometidos, o invasor não consegue ler outros segredos da conta AWS nem dar push no ECR.

## Consequências
- **Positivas**: Baixa barreira de entrada, segurança sólida desde o primeiro deploy, proteção contra vazamento acidental no Git.
- **Negativas / Trade-offs**: Enquanto o state for local, não há lock concorrente entre múltiplas pessoas e a perda da máquina local exige `terraform import` ou recriação do ambiente `dev`.
