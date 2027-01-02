# Tutorial 04: Módulo `rds` (MySQL 8.4 Privado + Secrets Manager)

## 1. Objetivo deste Bloco
Entender como o Terraform provisiona o banco MySQL 8.4 gerenciado em subnets privadas, gera uma senha forte segura para JDBC/Bash e publica os dados de conexão no AWS Secrets Manager sem expor credenciais no código.

## 2. Fluxo de Credenciais (Zero Hardcode)

```mermaid
flowchart LR
    RND["random_password.db<br/>24 chars seguros"]
    RDS["aws_db_instance.this<br/>MySQL 8.4 (Privado)"]
    SM["AWS Secrets Manager<br/>restapi/dev/rds-mysql"]
    EC2["EC2 deploy.sh<br/>(via IAM Role)"]

    RND -- "password" --> RDS
    RND -- "password" --> SM
    RDS -- "address, port, db_name" --> SM
    SM -- "GetSecretValue em runtime" --> EC2
```

## 3. Anatomia dos Recursos (`infra/terraform/modules/rds/main.tf`)

### A. `ephemeral "random_password" "db"` + Write-Only (`_wo`)
```hcl
ephemeral "random_password" "db" {
  length           = 24
  special          = true
  override_special = "!%-_=+"
}
```
- **Por que `ephemeral` + `password_wo` / `secret_string_wo`?**: A senha existe apenas em memória durante o `terraform apply` e é gravada como `null` no `terraform.tfstate` (zero credenciais em texto claro no state). Para rotacionar a senha no RDS e no Secrets Manager simultaneamente, basta incrementar `db_password_version` (`1` → `2`).
- **Por que `override_special = "!%-_=+"`?**: Caracteres como `/`, `@`, `"`, `'` quebram URLs JDBC ou strings JSON/SQL; já `$` e `#` causam bugs silenciosos ao carregar arquivos `.env` no Docker Compose (interpolação de variável ou comentário). Esse conjunto mantém alta entropia sem quebrar nenhum parser.

### B. `aws_db_subnet_group.this` + `aws_db_instance.this`
- `engine = "mysql"` e `engine_version = "8.4"`: mantém paridade exata com `image: mysql:8.4` do `docker-compose.yaml` local, evitando incompatibilidades com o Flyway (`V1__...` até `V18__...`) e o driver `mysql-connector-j`.
- `storage_type = "gp3"` + `storage_encrypted = true` + `max_allocated_storage = 50`: disco moderno, criptografado em repouso e com autoscaling de 20 GB até 50 GB caso o banco cresça.
- `publicly_accessible = false`: nenhum IP público é atribuído.
- **Parâmetros ajustados para `dev`** (em `dev/main.tf`):
  - `multi_az = false` (evita dobrar o custo da instância em `dev`).
  - `skip_final_snapshot = true` e `deletion_protection = false` (permite `terraform destroy` rápido).
  - Em `prod`, inverta os três valores acima para `true`/`false`/`true` e aumente `backup_retention_period` para `>= 7`.

### C. `aws_secretsmanager_secret` + `aws_secretsmanager_secret_version`
- Armazena um JSON estruturado já contendo a `jdbc_url` pronta:
  ```json
  {
    "username": "docker",
    "password": "...",
    "dbname": "docker_to_master",
    "host": "restapi-dev-mysql.xxxx.us-east-1.rds.amazonaws.com",
    "port": 3306,
    "jdbc_url": "jdbc:mysql://...:3306/docker_to_master?useTimezone=true&serverTimezone=UTC"
  }
  ```
- `recovery_window_in_days = 0` em `dev`: por padrão, o Secrets Manager retém segredos deletados por 30 dias e bloqueia criar outro com o mesmo nome. Em `dev`, `0` permite destruir e recriar o ambiente livremente.

## 4. Como Acessar o RDS Privado a partir da sua Máquina (Port Forwarding via SSM)
Quando precisar rodar consultas com DBeaver/MySQL CLI em `dev`, use a EC2 como túnel seguro sem abrir porta 22 nem expor o RDS:
```bash
INSTANCE_ID=$(terraform -chdir=infra/terraform/dev output -raw ec2_instance_id)
RDS_HOST=$(terraform -chdir=infra/terraform/dev output -raw rds_endpoint | cut -d: -f1)

aws ssm start-session \
  --region us-east-1 \
  --target "$INSTANCE_ID" \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "{\"host\":[\"$RDS_HOST\"],\"portNumber\":[\"3306\"],\"localPortNumber\":[\"3309\"]}"
```
Depois conecte seu cliente SQL em `127.0.0.1:3309`.
