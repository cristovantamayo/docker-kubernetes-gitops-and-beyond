# ADR-003: Rede Segmentada sem NAT Gateway e RDS MySQL 8.4 Privado

- **Status**: Aceito
- **Data**: 2027-01-01
- **Escopo**: Módulos `network` e `rds`

## Contexto
No ambiente local (`docker-compose.yaml`), o banco `mysql:8.4` roda em container com volume local. Na AWS, manter dados em container dentro da EC2 cria risco de perda de dados em recriação de instância e exige gestão manual de backups, patches e replicação.

## Decisão
- Provisionar uma **VPC dedicada (`10.0.0.0/16`)** com 2 subnets públicas e 2 subnets privadas em AZs distintas (`us-east-1a`, `us-east-1b`), **sem NAT Gateway**.
- Provisionar **Amazon RDS MySQL 8.4 (`db.t3.micro`)** nas subnets privadas com `publicly_accessible = false` e `storage_encrypted = true`.
- Restringir o Security Group do RDS (`rds-sg`) para aceitar TCP `3306` **apenas** a partir do Security Group da EC2 (`ec2-sg`).
- Gerar a senha com `random_password` e armazená-la no **AWS Secrets Manager**.

## Justificativa Técnica
- **Isolamento de dados**: O banco não possui IP público nem rota para o Internet Gateway. Mesmo que uma regra de firewall fosse mal configurada, não há roteamento externo para o RDS.
- **Referência SG-to-SG**: Liberar a porta `3306` por `referenced_security_group_id` em vez de CIDR/IP significa que o acesso continua funcionando mesmo se a EC2 mudar de IP privado ao ser recriada.
- **Economia de NAT Gateway**: Um NAT Gateway custa ~$32/mês fixos. Como o RDS é gerenciado pela AWS e não precisa iniciar conexões para a internet, a subnet privada isolada atende 100% do requisito a custo zero.
- **Segurança de credenciais**: Senhas nunca ficam em texto claro no `user_data` (que pode ser lido por qualquer usuário com `ec2:DescribeInstanceAttribute` ou via IMDS). A EC2 lê o segredo em tempo de execução via IAM Role.

## Alternativas Consideradas
1. **MySQL em container na própria EC2**: Mais barato, mas mistura estado com compute, compete por RAM na `t3.micro` (1 GB) e perde backups/patching automáticos.
2. **RDS na subnet pública com restrição de IP**: Aumenta superfície de ataque desnecessariamente e viola o princípio de defesa em profundidade.

## Consequências
- **Positivas**: Banco gerenciado, backups automáticos, versão idêntica ao local (MySQL 8.4), custo zero de NAT.
- **Negativas / Trade-offs**: Para conectar um cliente SQL local (DBeaver/MySQL Workbench) ao RDS em `dev`, é necessário usar *port forwarding* via AWS SSM Session Manager passando pela EC2.
