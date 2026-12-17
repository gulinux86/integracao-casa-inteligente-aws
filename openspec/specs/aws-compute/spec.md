# aws-compute Specification

## Purpose
TBD - created by archiving change m03-iac-plataforma-aws. Update Purpose after archive.
## Requirements
### Requirement: Registro de imagens
O ECR DEVE (SHALL) ter tags imutáveis, scan no push, criptografia KMS e lifecycle que mantém as últimas N imagens.

#### Scenario: Reenvio de tag
- **WHEN** o pipeline tenta enviar de novo uma tag já existente
- **THEN** o ECR recusa

### Requirement: ALB com health check e HTTPS opcional
O ALB DEVE (SHALL) ter target group com health check em `/health`, deregistration delay curto, access logs por variável e listener HTTPS com redirecionamento quando `certificate_arn` estiver definido.

#### Scenario: Com certificado
- **WHEN** `certificate_arn` é informado
- **THEN** existe listener 443 e o listener 80 responde 301 para HTTPS

#### Scenario: Sem certificado
- **WHEN** `certificate_arn` está vazio
- **THEN** existe só o listener 80 encaminhando, e a limitação está em `docs/checkov-findings.md`

### Requirement: Service ECS resiliente
O service DEVE (SHALL) usar Fargate em subnets privadas de 2 AZs, task definition com `readonlyRootFilesystem`, volume `/tmp`, sem privilégio e sem capabilities, log driver `awslogs` com retenção, circuit breaker de deployment com rollback e `health_check_grace_period_seconds`. A imagem é referenciada por tag imutável ou digest.

#### Scenario: Deploy quebrado
- **WHEN** a nova revisão não fica saudável
- **THEN** o circuit breaker faz rollback para a revisão anterior e o `terraform apply` falha

#### Scenario: Tag latest
- **WHEN** alguém passa uma imagem `:latest`
- **THEN** a validação da variável recusa

### Requirement: Autoscaling
O service DEVE (SHALL) escalar por target tracking de CPU e de `ALBRequestCountPerTarget`, entre mínimo e máximo por ambiente (dev 1–2, prod 2–6).

#### Scenario: Pico de requisições
- **WHEN** as requisições por target passam do alvo
- **THEN** o autoscaling adiciona tasks até o máximo

