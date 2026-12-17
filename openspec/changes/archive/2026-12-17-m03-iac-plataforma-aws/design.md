## Context

O bootstrap (Mudança 01) já cria o bucket de state, as roles OIDC e o permissions boundary. Esta mudança descreve a plataforma que o pipeline aplica. Só o `dev` será aplicado; o `prod` existe para mostrar a separação de ambientes e é validado no CI.

## Goals / Non-Goals

**Goals:** módulos pequenos e reaproveitáveis; dev barato e prod com HA; nenhum segredo no state; menor privilégio verificável por leitura do código.

**Non-Goals:** DNS e certificado (o usuário pode não ter domínio); multi-conta; WAF e tracing (Mudanças 05 e 06).

## Decisions

1. **Um módulo por responsabilidade** (`network`, `ecr`, `alb`, `ecs-service`, `secrets`); as raízes só ligam saídas a entradas. *Alternativa*: módulos públicos `terraform-aws-modules/*` (prontos, mas com centenas de variáveis que o avaliador teria de ler e com versões externas a fixar). Rejeitada.
2. **Pastas por ambiente com os mesmos arquivos e `terraform.tfvars` diferentes.** *Alternativa*: workspaces (ver ADR 004). Rejeitada.
3. **Backend com bucket por `-backend-config`**: o nome depende do ID da conta; o resto do backend está versionado. Evita placeholder no código.
4. **NAT gateway em vez de endpoints de interface**: os endpoints de interface (ECR API, ECR DKR, Secrets Manager, Logs) custam por hora e por AZ (4 × 2 AZs); a task ainda precisa de saída para a API do parceiro, então o NAT continua necessário. O endpoint de gateway do S3 é grátis e tira do NAT as camadas de imagem. Comparação em `docs/custo-finops.md`.
5. **`launch_type = FARGATE` e arquitetura `X86_64` por padrão**; `cpu_architecture = "ARM64"` está pronta e é recomendação de FinOps, mas exige imagem arm64 (build multi-arquitetura). *Alternativa*: Fargate Spot no dev (interrupções atrapalham a demonstração). Rejeitada por ora.
6. **`wait_for_steady_state = true`**: o `apply` do pipeline só termina com sucesso se o rollout terminar; um rollback do circuit breaker vira falha visível.
7. **Permissions boundary em toda role** criada pelos ambientes, exigido pela role de deploy (ADR 007).
8. **Container Insights ligado**: é a fonte de `RunningTaskCount` para o alarme de tasks abaixo do desejado (Mudança 05).
9. **Flow logs só de `REJECT`** por padrão: mantém o sinal de segurança com uma fração do volume de `ALL`.

### Recursos AWS pagos e a variável que os controla

| Recurso | Variável |
|---|---|
| NAT gateway + Elastic IP | `nat_gateway_count` |
| Fargate (vCPU, memória) | `task_cpu`, `task_memory`, `min_capacity`, `max_capacity`, `cpu_architecture` |
| ALB | sempre 1 por ambiente |
| CloudWatch Logs | `log_retention_days`, `flow_logs_traffic_type` |
| Container Insights | `container_insights` |
| S3 de access logs | `enable_alb_access_logs` |
| ECR armazenamento | `ecr_keep_last_images` |
| Secrets Manager | 1 segredo por ambiente |
| CMK KMS | `use_customer_managed_kms` |

## Risks / Trade-offs

- [Um NAT no dev é ponto único de falha de saída] → aceito no dev; prod usa um por AZ.
- [Sem HTTPS sem domínio] → documentado; módulo pronto para `certificate_arn`.
- [Primeiro apply sem imagem no ECR] → ordem documentada: `apply -target=module.ecr`, push da imagem, `apply` completo.
- [Política de deploy incompleta para alguma ação] → `AccessDenied` explícito no apply; correção é PR no bootstrap.

## Migration Plan

1. Bootstrap aplicado (Mudança 01).
2. `terraform init -backend-config=...`, `apply -target=module.ecr`, push da imagem, `apply -var image_tag=<sha>`.
3. Gravar o token (`docs/token-rotation.md`).
Rollback: ver proposal.

## Open Questions

- Domínio e certificado ACM para HTTPS (sem eles, só HTTP).
