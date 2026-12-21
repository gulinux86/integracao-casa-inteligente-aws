# ADR 012: Deploy rolling com circuit breaker, smoke test e rollback

- Status: aceito
- Data: 2026-12-17

## Contexto

O case pede deploy automatizado com estratégia de rollback e poucos passos manuais. Blue/green (RT07) é opcional.

## Decisão

- Deploy rolling do ECS com `minimum_healthy_percent = 100`, `maximum_percent = 200` e `deployment_circuit_breaker { enable = true, rollback = true }`: tasks novas que não ficam saudáveis fazem o ECS voltar sozinho.
- `wait_for_steady_state = true`: o `terraform apply` falha se o rollout falhar.
- Smoke test no workflow: `aws ecs wait services-stable`, revisão primária igual à do plan com `rolloutState = COMPLETED`, `/health` = 200.
- Se o apply ou o smoke test falhar, o workflow chama `aws ecs update-service --task-definition <anterior>` e termina com erro explícito.
- Deploy só por disparo manual, com aprovação humana no environment `prod` antes do job começar; o apply usa **o plan salvo** gerado no mesmo job.

## Alternativas consideradas

- **Blue/green com CodeDeploy** (RT07): troca de tráfego atômica e rollback por alarme, mas exige dois target groups, listener de teste, AppSpec, role do CodeDeploy e muda o modelo de deploy (o Terraform passa a ignorar a task definition do service). Avaliado na Mudança 06.
- **Blue/green, canary ou linear nativos do ECS** (RT07, revisão de 2026-12-21): o Terraform continua dono do service, mas exige segundo target group, listener rule de produção e mudanças no IAM do bootstrap. Não implementado; motivos e caminho no ADR 018.
- **Só o circuit breaker do ECS**: não pega uma aplicação que sobe saudável mas está errada; o smoke test cobre parte disso.
- **`terraform apply` sem plan salvo**: o que roda poderia diferir do que foi aprovado. Rejeitada.

## Consequências

- Depois de um rollback pelo workflow, o state aponta para a revisão nova e o service roda a anterior; o próximo deploy da `main` reconcilia (runbook, cenário 3).
- O smoke test não chama o parceiro (evita depender do token e da API real).
