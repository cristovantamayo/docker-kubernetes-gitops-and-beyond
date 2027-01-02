# Tutorial 05: Módulo `compute` (EC2, IAM, Bootstrap e Deploy via SSM)

## 1. Objetivo deste Bloco
Entender como a instância EC2 nasce configurada com Docker Compose v2, como a IAM Role autentica no ECR e no Secrets Manager sem chaves fixas e como funciona o script `/opt/restapi/deploy.sh`.

## 2. Sequência de Bootstrap e Deploy

```mermaid
sequenceDiagram
    participant TF as Terraform
    participant EC2 as EC2 (AL2023)
    participant SM as Secrets Manager
    participant ECR as Amazon ECR
    participant RDS as RDS MySQL 8.4

    TF->>EC2: Provisiona instância + IAM Profile + user_data
    Note over EC2: Instala Docker, jq e<br/>Docker Compose v2 plugin
    Note over EC2: Cria /opt/restapi/docker-compose.aws.yaml<br/>e /opt/restapi/deploy.sh
    EC2->>SM: GetSecretValue (via IAM Role)
    SM-->>EC2: JSON (jdbc_url, username, password)
    Note over EC2: Grava /opt/restapi/.env (chmod 600)
    EC2->>ECR: get-login-password + docker compose pull
    ECR-->>EC2: Imagem restapi:latest
    EC2->>RDS: Spring Boot + Flyway conecta na porta 3306
```

## 3. Anatomia dos Recursos (`infra/terraform/modules/compute/main.tf`)

### A. AMI Dinâmica (`data "aws_ami" "al2023"`)
- Busca sempre a versão mais recente do **Amazon Linux 2023 (`x86_64`)** diretamente da conta oficial da Amazon (`owners = ["amazon"]`). Evita AMI IDs hardcoded que ficam obsoletos ou variam por região.

### B. IAM Role + Instance Profile (Menor Privilégio)
A EC2 recebe uma identidade temporária rotacionada automaticamente pela AWS (sem `AWS_ACCESS_KEY_ID` em disco):
1. `AmazonSSMManagedInstanceCore`: registra a EC2 no AWS Systems Manager (permite `start-session` e `send-command` sem SSH).
2. `AmazonEC2ContainerRegistryReadOnly`: permite apenas `pull` do ECR (não permite `push` nem deletar imagens).
3. Política inline `secretsmanager:GetSecretValue`: restrita **exclusivamente** ao ARN `var.db_secret_arn`.

### C. Hardening e Controle de Custo na `aws_instance.this`
- `credit_specification { cpu_credits = "standard" }`: impede cobrança extra de CPU surplus caso um pico de carga (ex.: startup do Spring Boot) esgote os créditos da `t3.micro`.
- `metadata_options`:
  - `http_tokens = "required"`: força **IMDSv2** (proteção contra SSRF).
  - `http_put_response_hop_limit = 2`: permite que containers na bridge Docker alcancem o IMDSv2 se necessário (o padrão `1` causa timeout dentro de containers).
- `root_block_device`: volume `gp3` de 20 GB com `encrypted = true`.
- `aws_eip.this`: associa um **Elastic IP** fixo para que o endereço público não mude ao reiniciar/parar a EC2.

## 4. Como Funciona o `user_data.sh.tftpl`
O Terraform renderiza o template injetando variáveis (`${aws_region}`, `${ecr_repository_url}`, `${db_secret_arn}`), enquanto variáveis internas do Bash usam escape duplo (`$${VAR}`):

1. **Log centralizado**: redireciona toda saída do bootstrap para `/var/log/restapi-bootstrap.log` e `syslog`.
2. **Docker Compose v2**: baixa o binário oficial para `/usr/local/lib/docker/cli-plugins/docker-compose`, pois o repositório padrão do AL2023 instala `docker` sem o plugin `compose`.
3. **`/opt/restapi/docker-compose.aws.yaml`**:
   - Roda apenas o serviço `restapi` (banco está no RDS e Portainer fica só no ambiente local).
   - Monta o volume `uploads_data:/app/uploads` para persistir uploads entre recriações do container.
   - Configura rotação de logs (`max-size: "10m"`, `max-file: "3"`) para evitar que logs preencham os 20 GB do EBS.
4. **`/opt/restapi/deploy.sh`**:
   - Usa `umask 077` antes de gravar `/opt/restapi/.env` (permissão `600`, legível apenas pelo dono).
   - Executa `docker compose pull`, `up -d --remove-orphans` e `docker image prune -f` (limpa imagens antigas do disco).
   - No primeiro boot, falha de forma não-bloqueante (`|| echo ...`) caso a imagem ainda não tenha sido enviada ao ECR.

## 5. Comandos de Operação no Dia a Dia
```bash
INSTANCE_ID=$(terraform -chdir=infra/terraform/dev output -raw ec2_instance_id)

# Disparar novo deploy após push no ECR (sem abrir SSH)
aws ssm send-command \
  --region us-east-1 \
  --instance-ids "$INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --parameters 'commands=["sudo /opt/restapi/deploy.sh"]'

# Abrir terminal interativo na EC2 para inspecionar logs
aws ssm start-session --region us-east-1 --target "$INSTANCE_ID"

# Dentro da EC2:
# cat /var/log/restapi-bootstrap.log
# docker compose -f /opt/restapi/docker-compose.aws.yaml ps
# docker compose -f /opt/restapi/docker-compose.aws.yaml logs -f restapi
```
