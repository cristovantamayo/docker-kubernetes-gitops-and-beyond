# Documentação de Infraestrutura — ADRs e Tutoriais

Documentação organizada em **dois blocos complementares** para facilitar o entendimento progressivo:
- **ADRs (`adr/`)**: explicam o **porquê** de cada escolha arquitetural, alternativas descartadas e trade-offs.
- **Tutoriais (`tutorials/`)**: explicam o **como** cada módulo Terraform funciona na prática, em ordem lógica de execução.

---

## Bloco 1 — Architecture Decision Records (ADRs)

| ID | Decisão | Escopo |
| :--- | :--- | :--- |
| [ADR-001](./adr/ADR-001-estrutura-modular-infra.md) | Estrutura modular `infra/terraform/{modules,dev}` | Organização de pastas e isolamento de state |
| [ADR-002](./adr/ADR-002-compute-ec2-docker-compose.md) | Compute com EC2 (AL2023 + Docker Compose v2) e ECR | Runtime, registry e hardening da instância |
| [ADR-003](./adr/ADR-003-rede-e-banco-rds-privado.md) | Rede segmentada sem NAT Gateway e RDS MySQL 8.4 privado | VPC, isolamento de dados e Secrets Manager |
| [ADR-004](./adr/ADR-004-state-e-seguranca-operacional.md) | State local com trilha para S3 e segurança operacional | State, `.gitignore` e IAM de menor privilégio |
| [ADR-005](./adr/ADR-005-versoes-modernas-ephemeral-e-profile.md) | Versões modernas (`TF >= 1.17`, `AWS ~> 6.75`), `ephemeral`/`_wo` e perfil `tf014-admin` | Zero senhas no state e autenticação `AssumeRole` |
| [ADR-006](./adr/ADR-006-cicd-ecr-github-oidc-e-provider-github.md) | CI/CD com ECR, GitHub OIDC de menor privilégio e provider `integrations/github` | Automação AWS ↔ GitHub e separação Infra vs. App |

---

## Bloco 2 — Trilha de Tutoriais (Ordem Cognitiva)

Siga nesta ordem para entender a arquitetura de fora para dentro:

1. [01 — Fundamentos e Orquestração do Ambiente `dev`](./tutorials/01-fundamentos-e-orquestracao-dev.md)
   *Como `versions.tf`, `providers.tf`, `variables.tf`, `main.tf` e `outputs.tf` conectam os 4 módulos.*
2. [02 — Módulo `network`](./tutorials/02-modulo-network.md)
   *VPC, Subnets públicas/privadas, IGW, Route Tables e Security Groups encadeados (SG-to-SG).*
3. [03 — Módulo `ecr`](./tutorials/03-modulo-ecr.md)
   *Repositório Docker privado, scan on push, criptografia e lifecycle policy.*
4. [04 — Módulo `rds` e Secrets Manager](./tutorials/04-modulo-rds-e-secrets.md)
   *MySQL 8.4 em subnet privada, `random_password` seguro para `.env`/JDBC e túnel SSM para cliente SQL.*
5. [05 — Módulo `compute` e Bootstrap](./tutorials/05-modulo-compute-e-bootstrap.md)
   *AMI AL2023, IAM Instance Profile, IMDSv2 (`hop_limit=2`), créditos T3, `user_data.sh.tftpl` e deploy via SSM.*
6. [06 — Módulo `github-oidc` e Esteira CI/CD](./tutorials/06-modulo-github-oidc-e-cicd.md)
   *OIDC sem chaves estáticas, menor privilégio (ECR + SSM), sincronização automática via `integrations/github` e fluxo do GitHub Actions.*

---

## Guia Rápido de Execução
Para rodar os comandos de provisionamento e deploy direto no terminal, consulte [infra/terraform/README.md](../terraform/README.md).
