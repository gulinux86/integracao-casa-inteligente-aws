# alarms Specification

## Purpose
TBD - created by archiving change m05-observabilidade-e-slo. Update Purpose after archive.
## Requirements
### Requirement: Alarmes operacionais
O módulo DEVE (SHALL) criar, com ações no tópico SNS, os alarmes: taxa de 5xx do ALB por metric math, p95 do `TargetResponseTime`, `UpstreamUnauthorized > 0` (token expirado), `CircuitOpen > 0`, `SecretAccessFailures > 0`, tasks rodando abaixo das desejadas e hosts não saudáveis. Cada alarme tem descrição com link para a seção do runbook, período e avaliação definidos e `treat_missing_data` escolhido de propósito.

#### Scenario: Token expira
- **WHEN** o parceiro recusa o token depois da releitura
- **THEN** o alarme `upstream-unauthorized` dispara em até 5 minutos com o link para `docs/runbook.md#1-token-do-parceiro-expirado-401`

#### Scenario: Sem tráfego
- **WHEN** não há requisições
- **THEN** os alarmes de erro ficam OK (`notBreaching`)

#### Scenario: Container Insights para de publicar
- **WHEN** as métricas de tasks somem
- **THEN** o alarme de tasks abaixo do desejado dispara (`breaching`)

### Requirement: Notificação por e-mail
O tópico SNS DEVE (SHALL) aceitar assinatura de e-mail vinda de variável, e só o serviço CloudWatch pode publicar nele.

#### Scenario: E-mail configurado
- **WHEN** `alarm_email` é definido e o destinatário confirma a assinatura
- **THEN** alarmes e retornos para OK chegam por e-mail

