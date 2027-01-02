# ADR-005: Versões Modernas do Terraform/Providers, Zero Senhas no State e Perfil AssumeRole

- **Status**: Aceito
- **Data**: 2027-01-02
- **Escopo**: `infra/terraform/dev/versions.tf`, `infra/terraform/dev/providers.tf`, `infra/terraform/modules/rds/`
- **Relacionado a**: [ADR-004](./ADR-004-state-e-seguranca-operacional.md)

## Contexto
A versão inicial de `versions.tf` utilizava pisos conservadores (`Terraform >= 1.6.0`, `hashicorp/aws ~> 5.0`, `hashicorp/random ~> 3.6`), o que travava o provider AWS na major v5 e mantinha a senha do RDS gravada em texto claro no `terraform.tfstate` via `resource "random_password"`. Além disso, a autenticação local na AWS é feita via perfil AWS CLI com `AssumeRole` (`tf014-admin`).

## Decisão
- Atualizar as constraints para a geração atual:
  - `required_version = ">= 1.17.0"`
  - `hashicorp/aws ~> 6.75`
  - `hashicorp/random ~> 3.7`
- Substituir `resource "random_password"` por **`ephemeral "random_password"`** combinado com argumentos **write-only** (`password_wo` / `password_wo_version` no `aws_db_instance` e `secret_string_wo` / `secret_string_wo_version` no `aws_secretsmanager_secret_version`), controlados pela variável compartilhada `db_password_version`.
- Parametrizar a autenticação local via `variable "aws_profile"` (`default = "tf014-admin"`) em `provider "aws"`, mantendo compatibilidade com `aws_profile = null` em futuros pipelines CI/CD.

## Justificativa Técnica
- **Zero débito técnico de migração**: iniciar um projeto *greenfield* direto na v6 do provider AWS elimina retrabalho futuro de migração v5 → v6 (o código já adota `domain = "vpc"` em `aws_eip`, booleans estritos e regras separadas de Security Group).
- **Zero credenciais em texto claro no state**: com `ephemeral` + `_wo` (Terraform 1.11+ / AWS Provider v6), a senha existe apenas em memória durante o `terraform apply` e é persistida como `null` no `terraform.tfstate`. Mesmo com state local na PoC, o risco de vazamento da senha do banco via state é eliminado.
- **Rotação sincronizada**: como `password_wo_version` e `secret_string_wo_version` referenciam o mesmo contador `var.db_password_version`, incrementar o valor rotaciona RDS e Secrets Manager juntos na mesma execução.
- **Autenticação local sem credenciais no HCL**: referenciar `profile = var.aws_profile` delega o `sts:AssumeRole` (`tf014` → `TerraformExecutionRole`) ao `~/.aws/config`, sem hardcode de ARNs ou chaves no código Terraform.

## Alternativas Consideradas
1. **Manter `hashicorp/aws ~> 5.0` e `resource "random_password"`**: funcional, mas gera débito técnico imediato e persiste a senha do MySQL em texto claro no `terraform.tfstate`.
2. **Hardcode de `assume_role {}` em `providers.tf`**: acopla o código a uma Role/Account ID específicos e dificulta reuso em outros ambientes ou contas.

## Consequências
- **Positivas**: State limpo sem senhas, alinhamento às versões atuais do ecossistema Terraform, rotação controlada por versão, compatibilidade direta com `tf014-admin`.
- **Negativas / Trade-offs**: Exige Terraform CLI `>= 1.17.0` na máquina local; rotação da senha depende de incremento explícito de `db_password_version` seguido de `/opt/restapi/deploy.sh` na EC2.
