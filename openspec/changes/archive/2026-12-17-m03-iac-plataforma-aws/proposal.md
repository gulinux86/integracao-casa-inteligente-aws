## Why

O serviço precisa rodar na AWS com rede isolada, alta disponibilidade e menor privilégio, tudo como código e reaproveitável entre ambientes.

Requisitos do case cobertos: **RT02** (VPC, ECS Fargate, ALB), **RT04** (segredo e KMS, IAM de menor privilégio), **RT06** (2 AZs, health checks, autoscaling), além das tags obrigatórias.

## What Changes

- Módulos `network`, `ecr`, `alb`, `ecs-service` e `secrets`, cada um com README.
- Raízes `infra/envs/dev` e `infra/envs/prod` com backend S3 (`use_lockfile = true`) e dimensionamento por `terraform.tfvars`.
- `docs/token-rotation.md` e `docs/checkov-findings.md`; `.trivyignore.yaml` com exceções justificadas.
- Política de deploy do bootstrap troca `s3:*` por ações explícitas.

## Capabilities

### New Capabilities
- `aws-network`: VPC, subnets, NAT por variável, endpoint S3, flow logs, security groups.
- `aws-compute`: ECR, ALB, ECS Fargate, deploy com circuit breaker e autoscaling.
- `aws-iam-least-privilege`: execution role e task role separadas, com boundary.
- `partner-secret`: segredo sem valor no Terraform, CMK opcional, procedimento de troca.

### Modified Capabilities
- Nenhuma.

## Impact

- **Custo** (recursos pagos introduzidos; valores em `docs/custo-finops.md`, todos estimativa): NAT gateway (hora + GB processado; `nat_gateway_count`), ALB (hora + LCU), Fargate (vCPU e GB por hora; `task_cpu`, `task_memory`, `min_capacity`), CloudWatch Logs (ingestão e armazenamento; `log_retention_days`, `flow_logs_traffic_type`), Container Insights (`container_insights`), Secrets Manager (US$ 0,40/segredo/mês + chamadas), ECR (armazenamento; `ecr_keep_last_images`), Elastic IP público (hora), S3 de access logs (`enable_alb_access_logs`), CMK opcional (`use_customer_managed_kms`).
- **Rollback**: nada é aplicado por esta mudança. Depois do apply do usuário, desfazer é `terraform destroy` em `infra/envs/dev` (ordem em `docs/ARCHITECTURE.md`) ou reverter o commit e aplicar.
