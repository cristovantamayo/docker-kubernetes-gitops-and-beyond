# ADR-002: Compute com EC2 (AL2023 + Docker Compose v2) e ECR

- **Status**: Aceito
- **Data**: 2027-01-01
- **Escopo**: Módulos `ecr` e `compute`

## Contexto
A aplicação `restapi` é empacotada via Dockerfile multi-stage (Java 21 JRE Alpine, porta `8080`) e executada localmente com Docker Compose. O objetivo em `dev` é implantar na AWS com menor custo possível (compatível com Free Tier), mantendo boas práticas de segurança e fluxo de deploy automatizável.

## Decisão
- Hospedar a aplicação em uma instância **EC2 `t3.micro` (Amazon Linux 2023 x86_64)** com **Docker + Docker Compose v2**, rodando um compose dedicado para nuvem (`/opt/restapi/docker-compose.aws.yaml`) sem container de banco local nem Portainer.
- Armazenar a imagem Docker no **Amazon ECR** privado com `scan_on_push` e retenção de 5 imagens.
- Aplicar hardening na EC2: **IMDSv2 obrigatório (`hop_limit = 2`)**, **`cpu_credits = "standard"`**, **EBS `gp3` criptografado** e acesso via **AWS SSM Session Manager** (sem porta 22 aberta).

## Justificativa Técnica
- **Custo previsível**: `t3.micro` + `cpu_credits = "standard"` elimina cobranças surpresas de *CPU surplus credits* (comportamento padrão `unlimited` em T3). O lifecycle policy do ECR mantém o uso dentro da faixa gratuita/mínima.
- **Segurança de metadados em containers**: `http_tokens = "required"` bloqueia ataques SSRF contra o endpoint de metadados (IMDSv1). `http_put_response_hop_limit = 2` garante que processos dentro da bridge network do Docker não sofram timeout ao solicitar token IMDSv2.
- **Zero SSH exposto**: Usar `AmazonSSMManagedInstanceCore` elimina gestão de chaves `.pem`, reduz superfície de ataque (porta 22 fechada) e registra auditoria de sessões/comandos no CloudTrail.
- **Desacoplamento de build e runtime**: O build ocorre localmente (ou em CI) e sobe para o ECR; a EC2 apenas faz `pull`, reduzindo consumo de CPU/RAM na `t3.micro` (1 GB RAM não suportaria compilar Maven + rodar JVM confortavelmente).

## Alternativas Consideradas
1. **ECS Fargate + ALB**: Arquitetura ideal para produção escalável, porém adiciona custo fixo de ALB (~$16–20/mês) e maior complexidade inicial para `dev`.
2. **AWS App Runner**: Simples de operar, mas abstrai o Docker Compose e exige VPC Connector para acessar o RDS privado.

## Consequências
- **Positivas**: Custo mínimo, reaproveitamento direto do conhecimento de Docker Compose, deploy remoto em um único comando SSM (`deploy.sh`).
- **Negativas / Trade-offs**: Instância única (sem alta disponibilidade automática nem HTTPS nativo até que um ALB/proxy seja adicionado).
