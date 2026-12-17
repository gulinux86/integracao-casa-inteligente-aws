## 1. Módulos

- [x] 1.1 Módulo `network` (VPC, 2 AZs, NAT por variável, endpoint S3, flow logs, SG padrão fechado). Verificação: `terraform -chdir=infra/modules/network init -backend=false && terraform -chdir=infra/modules/network validate`
- [x] 1.2 Módulo `ecr` (imutável, scan, KMS, lifecycle). Verificação: `terraform -chdir=infra/modules/ecr validate`
- [x] 1.3 Módulo `alb` (health check, HTTPS opcional, access logs opcionais). Verificação: `terraform -chdir=infra/modules/alb validate`
- [x] 1.4 Módulo `secrets` (sem versão, CMK opcional). Verificação: `terraform -chdir=infra/modules/secrets validate && ! grep -r secret_version infra --include=*.tf`
- [x] 1.5 Módulo `ecs-service` (task endurecida, circuit breaker, autoscaling, duas roles). Verificação: `terraform -chdir=infra/modules/ecs-service validate`

## 2. Ambientes

- [x] 2.1 `envs/dev` e `envs/prod` com backend `use_lockfile` e tfvars de dimensionamento. Verificação: `for e in dev prod; do terraform -chdir=infra/envs/$e init -backend=false && terraform -chdir=infra/envs/$e validate; done`
- [x] 2.2 Lint e scans. Verificação: `terraform fmt -check -recursive infra && tflint --recursive && checkov -d infra --framework terraform && trivy config --ignorefile .trivyignore.yaml .`

## 3. Documentação

- [x] 3.1 `docs/token-rotation.md` e `docs/checkov-findings.md`. Verificação: `grep -c "file:///dev/stdin" docs/token-rotation.md`
