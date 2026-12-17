# aws-network Specification

## Purpose
Rede da plataforma: VPC em duas AZs, subnets públicas e privadas, NAT por variável, endpoint S3, flow logs e isolamento das tasks.
## Requirements
### Requirement: VPC em duas AZs
A rede DEVE (SHALL) ter uma VPC com subnets públicas e privadas em pelo menos 2 AZs, internet gateway, NAT gateways em quantidade definida por `nat_gateway_count` (1 no dev, um por AZ no prod), endpoint de gateway do S3 nas route tables privadas e security group padrão sem regras.

#### Scenario: Perda de uma AZ no prod
- **WHEN** uma AZ fica indisponível no prod
- **THEN** a outra AZ continua com subnets privadas, NAT próprio e tasks atendendo

#### Scenario: Dev com um NAT
- **WHEN** o dev é aplicado com `nat_gateway_count = 1`
- **THEN** as duas route tables privadas apontam para o mesmo NAT

### Requirement: Isolamento de rede das tasks
As tasks DEVEM (SHALL) rodar só em subnets privadas, sem IP público; o security group das tasks aceita só a porta da aplicação vinda do security group do ALB e só permite saída na porta 443.

#### Scenario: Acesso direto à task
- **WHEN** alguém na internet tenta acessar o IP de uma task
- **THEN** não há rota nem regra de entrada que permita

#### Scenario: Saída não HTTPS
- **WHEN** a task tenta abrir conexão de saída na porta 80
- **THEN** o security group bloqueia

### Requirement: Flow logs
A VPC DEVE (SHALL) enviar flow logs ao CloudWatch Logs com retenção definida e role com permissions boundary.

#### Scenario: Conexão rejeitada
- **WHEN** um pacote é rejeitado por security group
- **THEN** o registro aparece em `/casa-inteligente/<env>/vpc-flow-logs`

