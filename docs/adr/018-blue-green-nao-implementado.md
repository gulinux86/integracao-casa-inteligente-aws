# ADR 018: Blue/green não implementado (nativo do ECS ou CodeDeploy)

- Status: aceito
- Data: 2026-12-17
- Revisado: 2026-12-21, depois de conferir a documentação atual da AWS e do provider Terraform

## Contexto

O RT07 (opcional) pede uma estratégia blue/green ou canary com rollback automático em caso de falha.

A versão original deste ADR (2026-12-17) comparou o deploy rolling só com o blue/green do **AWS CodeDeploy**. A AWS lançou depois (a política gerenciada do recurso, `AmazonECSInfrastructureRolePolicyForLoadBalancers`, é de 2025-07-17) as estratégias **nativas** do ECS, sem CodeDeploy:

- `deployment_controller` continua do tipo `ECS`; a estratégia vai em `deploymentConfiguration.strategy`, com os valores `ROLLING`, `BLUE_GREEN`, `LINEAR` e `CANARY`.
- O ECS sobe a revisão nova no target group alternativo (verde), troca o tráfego mexendo numa *listener rule* de produção (de uma vez no `BLUE_GREEN`, em passos no `CANARY` e no `LINEAR`), mantém as duas revisões pelo `bake_time_in_minutes` e só então desliga a azul.
- Rollback automático pelo circuit breaker de deployment e por alarmes do CloudWatch (`alarms { rollback = true }`). Opcionalmente, *lifecycle hooks* (Lambda ou pausa) em etapas como `POST_TEST_TRAFFIC_SHIFT` e `PRE_PRODUCTION_TRAFFIC_SHIFT`.
- No Terraform, `aws_ecs_service` tem `deployment_configuration { strategy, bake_time_in_minutes, canary_configuration, linear_configuration, lifecycle_hook }` e `load_balancer { advanced_configuration { alternate_target_group_arn, production_listener_rule, role_arn, test_listener_rule } }`. O provider usado aqui (`~> 6.75`) já tem esses campos.
- O recurso não tem custo próprio; durante a troca e o *bake time* as duas revisões rodam juntas, como no rolling com `maximum_percent = 200`.

## Decisão

Manter o deploy rolling com circuit breaker, smoke test e rollback pelo workflow (ADR 012). Não implementar blue/green nesta entrega, nem nativo nem com CodeDeploy. Se for implementado, será o **nativo do ECS**, não o CodeDeploy.

## Motivos

- **Ganho pequeno neste serviço**: sem estado, 1 a 2 tasks, deploy de poucos minutos. O rolling com 100%/200% já não derruba capacidade, o circuit breaker já volta sozinho e o smoke test confere a revisão nova. O que o blue/green acrescentaria é a troca atômica, o teste antes de expor o tráfego e o canário, que valem mais com tráfego real.
- **Muda o IAM do bootstrap**: o ECS precisa de uma role de infraestrutura que altere target groups e listener rules. A role de deploy não tem `iam:AttachRolePolicy` (ADR 007), então a política gerenciada da AWS não pode ser anexada: seria uma política inline equivalente, o permissions boundary teria de liberar ações do Elastic Load Balancing e o `iam:PassRole` teria de incluir o serviço `ecs.amazonaws.com`. É uma mudança no bootstrap, aplicado à mão, e amplia o que a role de deploy pode conceder.
- **Muda o ALB**: hoje o listener encaminha pela ação padrão. O blue/green nativo exige uma listener rule de produção (e, para testar antes, uma de teste), além do segundo target group.
- **Motivo da versão original que não vale mais**: "o service deixa de ser atualizado pelo Terraform". Isso vale só para o CodeDeploy (controlador `CODE_DEPLOY`, `ignore_changes` em `task_definition` e `load_balancer`, AppSpec no pipeline). Com o blue/green nativo, o Terraform continua dono do service.

## Alternativas consideradas

- **Blue/green nativo do ECS**: a melhor opção quando o ganho justificar; ver o caminho de migração.
- **Canary ou linear nativos do ECS**: mesmos requisitos do blue/green nativo, com troca gradual (`canary_percent`, `step_percent`). Fazem mais sentido que o blue/green com tráfego real.
- **CodeDeploy**: rejeitado. Tira a task definition e o target group ativo do state, exige AppSpec e `create-deployment` no pipeline, e mais recursos (application, deployment group, role). O próprio ECS agora faz o mesmo sem isso.

## Caminho de migração (blue/green nativo)

1. **Módulo `alb`**: segundo target group (`-green`); trocar a ação padrão do listener por uma `aws_lb_listener_rule` de produção (a ação padrão vira uma resposta fixa); opcionalmente uma listener rule de teste, por exemplo com um cabeçalho, restrita a quem testa.
2. **Bootstrap**: permissions boundary com as ações do Elastic Load Balancing que a role de infraestrutura precisa, e `iam:PassRole` da role de deploy liberado para `ecs.amazonaws.com`. Aplicar à mão, como todo o bootstrap.
3. **Workload**: role de infraestrutura do ECS (`casa-inteligente-<env>-ecs-infra`, confiança em `ecs.amazonaws.com`, com o boundary), com política inline equivalente à `AmazonECSInfrastructureRolePolicyForLoadBalancers`, limitada aos target groups e listeners do projeto. A role de deploy já cria roles com esse prefixo.
4. **Módulo `ecs-service`**: `deployment_configuration { strategy = "BLUE_GREEN", bake_time_in_minutes = 5 }`, `load_balancer { advanced_configuration { ... } }` e `alarms { alarm_names = [5xx, p95, hosts não saudáveis], enable = true, rollback = true }`, mantendo o `deployment_circuit_breaker`.
5. **Workflow**: o smoke test pode rodar na listener rule de teste antes da troca (hook `POST_TEST_TRAFFIC_SHIFT`, Lambda ou pausa). O rollback pelo workflow pode ser revisto, já que o ECS passa a voltar sozinho também por alarme.

Gatilhos para migrar: tráfego real (o canário passa a valer), exigência de validar antes de expor ao usuário, ou deploys que mudam contrato e precisam de troca atômica.

## Fontes (consultadas em 2026-12-21)

- AWS, *Amazon ECS blue/green service deployments workflow*: <https://docs.aws.amazon.com/AmazonECS/latest/developerguide/blue-green-deployment-how-it-works.html>
- AWS, *Creating an Amazon ECS blue/green deployment*: <https://docs.aws.amazon.com/AmazonECS/latest/developerguide/deploy-blue-green-service.html>
- AWS, *Application Load Balancer resources for blue/green deployments*: <https://docs.aws.amazon.com/AmazonECS/latest/developerguide/alb-resources-for-blue-green.html>
- AWS, *Amazon ECS canary deployments*: <https://docs.aws.amazon.com/AmazonECS/latest/developerguide/canary-deployment.html>
- AWS, *Migrating from a CodeDeploy blue/green to an Amazon ECS blue/green service deployment*: <https://docs.aws.amazon.com/AmazonECS/latest/developerguide/migrate-code-deploy-to-ecs-blue-green.html>
- Terraform AWS provider, `aws_ecs_service`: <https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ecs_service>
