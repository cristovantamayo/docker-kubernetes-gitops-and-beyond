# ADR-001: Estrutura Modular da Pasta `infra/terraform`

- **Status**: Aceito
- **Data**: 2027-01-01
- **Escopo**: Organização de diretórios em `infra/terraform/`

## Contexto
A aplicação `restapi` possui código-fonte Java/Spring Boot em `restapi/` e um `docker-compose.yaml` na raiz `dockerization/` voltado para desenvolvimento local. Ao introduzir Infraestrutura como Código (IaC) para a AWS, é necessário evitar acoplamento entre código de aplicação e código de infraestrutura, além de permitir a evolução futura para múltiplos ambientes (`dev`, `staging`, `prod`).

## Decisão
Adotar a separação em duas camadas dentro de `infra/terraform/`:

```text
infra/terraform/
├── modules/          # Blocos reutilizáveis e agnósticos de ambiente
│   ├── network/
│   ├── ecr/
│   ├── rds/
│   └── compute/
└── dev/              # Root module (composição + state isolado do ambiente dev)
```

## Justificativa Técnica
- **Separação de responsabilidades (SoC)**: Cada módulo encapsula um domínio coeso (rede, registry, banco, compute) com interface explícita (`variables.tf` como entrada e `outputs.tf` como saída).
- **Isolamento de blast radius (State por ambiente)**: Ao manter `dev/` como *root module* independente, criar `prod/` no futuro significa apenas duplicar a composição (ou referenciar os mesmos módulos) com um `terraform.tfstate` separado. Uma alteração em `dev` nunca afeta o state de `prod`.
- **Reutilização sem duplicação (DRY controlado)**: Regras de segurança (ex.: IMDSv2 obrigatório, EBS criptografado, SG-to-SG) ficam centralizadas nos módulos e são herdadas por todos os ambientes.
- **Desacoplamento da aplicação**: Manter `infra/` fora de `restapi/` respeita o padrão já adotado pelo `docker-compose.yaml` e permite pipelines de CI/CD independentes (pipeline de infra vs. pipeline de build/deploy da imagem).

## Alternativas Consideradas
1. **Estrutura Flat (todos os `.tf` em `infra/terraform/dev/`)**: Mais rápida no dia 1, porém gera duplicação integral ao criar `staging`/`prod` e dificulta leitura conforme o número de recursos cresce.
2. **Terraform Workspaces no mesmo diretório**: Compartilham o mesmo código-raiz, aumentando o risco de aplicar variáveis erradas no ambiente errado e dificultando divergências legítimas entre `dev` e `prod` (ex.: `multi_az`, `deletion_protection`).

## Consequências
- **Positivas**: Navegação previsível, reuso imediato para novos ambientes, menor carga cognitiva por arquivo.
- **Negativas / Trade-offs**: Exige passar outputs de um módulo como inputs de outro em `dev/main.tf` (mais verbosidade inicial).
