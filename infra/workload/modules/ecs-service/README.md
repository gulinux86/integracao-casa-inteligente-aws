# Módulo `ecs-service`

Task definition Fargate e service atrás do ALB, com autoscaling e duas roles IAM separadas. O cluster vem da camada `foundation` (módulo `ecs-cluster`), pelas entradas `cluster_arn` e `cluster_name`.

- **Task definition**: `readonlyRootFilesystem = true`, volume efêmero só em `/tmp`, usuário `65532`, `privileged = false`, todas as capabilities do Linux removidas, `initProcessEnabled`, log driver `awslogs` em modo `non-blocking` para um log group com retenção, `runtime_platform` com `cpu_architecture` variável. A imagem é passada por tag imutável (SHA do git) ou digest; `latest` é recusada por validação.
- **Service**: subnets privadas em 2 AZs, sem IP público, circuit breaker de deployment com rollback, `health_check_grace_period_seconds`, rebalanceamento entre AZs, `wait_for_steady_state` (o `apply` falha se o rollout falhar), `enable_execute_command = false`.
- **Autoscaling**: target tracking por CPU (`cpu_target_percent`) e por `ALBRequestCountPerTarget` (`requests_per_target`), entre `min_capacity` e `max_capacity`.
- **IAM**: execution role só com pull do ECR deste repositório e escrita no próprio log group; task role só com `secretsmanager:GetSecretValue` no ARN do token e, com CMK, `kms:Decrypt` com `kms:ViaService`. As duas com o permissions boundary do bootstrap. O único curinga é `ecr:GetAuthorizationToken`, que não aceita recurso.
- **Rede**: task aceita só a porta da aplicação a partir do security group do ALB; sai só em 443.

Saídas: `cluster_name`, `service_name`, `task_definition_arn`, `task_definition_family`, `log_group_name`, `task_role_arn`, `task_security_group_id`.
