# ADR 018: Blue/green com CodeDeploy não implementado

- Status: aceito
- Data: 2026-12-17

## Contexto

O RT07 (opcional) pede blue/green com CodeDeploy: dois target groups, listener de teste e rollback automático pelos alarmes.

## Decisão

Manter o deploy rolling com circuit breaker, smoke test e rollback pelo workflow (ADR 012). Não implementar CodeDeploy nesta entrega.

## Motivos

- Com o controlador `CODE_DEPLOY`, o service deixa de ser atualizado pelo Terraform: a task definition e o target group ativo passam a mudar fora do state (o Terraform precisa de `ignore_changes` em `task_definition` e `load_balancer`), o pipeline passa a gerar AppSpec e chamar `aws deploy create-deployment`. Muda o modelo mental de "o que está no Git é o que está na AWS".
- Ganho real para um serviço sem estado, com 1–2 tasks e deploy de poucos minutos: pequeno. O rolling com 100%/200% já não derruba capacidade, e o circuit breaker já volta sozinho.
- Mais recursos: segundo target group, listener de teste (porta extra no security group), role do CodeDeploy, application e deployment group.

## Caminho de migração (quando valer a pena)

1. No módulo `alb`: segundo target group (`-green`) e listener de teste (ex.: 8443) restrito a CIDRs internos.
2. No módulo `ecs-service`: `deployment_controller { type = "CODE_DEPLOY" }`, `lifecycle { ignore_changes = [task_definition, load_balancer] }`, remover `deployment_circuit_breaker` (não se aplica ao CodeDeploy).
3. Novo módulo `codedeploy`: `aws_codedeploy_app` (ECS), `aws_codedeploy_deployment_group` com `blue_green_deployment_config` (`ECSAllAtOnce` ou `ECSCanary10Percent5Minutes`), `auto_rollback_configuration` em `DEPLOYMENT_FAILURE` e `DEPLOYMENT_STOP_ON_ALARM`, e `alarm_configuration` com os alarmes de 5xx, latência p95 e hosts não saudáveis da Mudança 05.
4. No `terraform-deploy.yml`: registrar a task definition nova (`aws ecs register-task-definition`), gerar `appspec.yaml` e chamar `aws deploy create-deployment`; o smoke test passa a rodar no listener de teste antes da troca (hook `AfterAllowTestTraffic`).
5. A role de deploy ganha `codedeploy:*` no application do projeto e `iam:PassRole` para a role do CodeDeploy.

Gatilhos para migrar: mais tráfego (canário vale mais), exigência de validação antes de expor ao usuário, ou deploys que mudam esquema/contrato e precisam de troca atômica.
