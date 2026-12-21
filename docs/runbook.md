# Runbook

Procedimentos para os incidentes mais prováveis. Os alarmes do CloudWatch apontam para as seções abaixo.

## Antes de começar

```bash
export AWS_REGION=us-east-1
ENV=dev                                   # ou prod
P=casa-inteligente-$ENV
CLUSTER=$P-cluster; SERVICE=$P-service
LOG=/casa-inteligente/$ENV/service
# Cada camada do Terraform tem o próprio state (ADR 023); o workload tem as saídas da aplicação.
BUCKET=$(terraform -chdir=infra/bootstrap output -raw state_bucket_name)
terraform -chdir=infra/workload init -reconfigure \
  -backend-config=environments/$ENV/backend.hcl -backend-config="bucket=$BUCKET" >/dev/null
URL=$(terraform -chdir=infra/workload output -raw service_url)
```

- Dashboard: CloudWatch → Dashboards → `casa-inteligente-<env>-slis`.
- Consultas de Logs Insights: CloudWatch → Logs Insights → log group `/casa-inteligente/<env>/service`. Todas as linhas são JSON; os campos (`event`, `upstreamStatus`, `upstreamLatencyMs`, `requestId`, `status`, `path`, `durationMs`) já vêm indexados.
- Nunca cole token, API key ou credencial em chat, ticket ou neste repositório.

**Escalonamento padrão**: quem está de plantão → dono do serviço (`CODEOWNERS`) → contato técnico do parceiro (canal definido no contrato) para problemas do lado do parceiro.

---

## 1. Token do parceiro expirado (401)

**Sintoma**: `/dispositivos` responde **502** com `type` `urn:casa-inteligente:problem:upstream-auth-failed`. `/health` continua 200.

**Alarme**: `casa-inteligente-<env>-upstream-unauthorized` (soma de `UpstreamUnauthorized` > 0 em 5 min). O alarme `slo-burn-fast` pode disparar junto.

**Como confirmar**: o serviço já relê o segredo uma vez ao receber 401; se o alarme disparou, o token **no segredo** também foi recusado.

```
fields @timestamp, event, upstreamStatus, requestId
| filter event in ["upstream_token_refresh", "upstream_unauthorized", "secret_loaded"]
| sort @timestamp desc | limit 50
```

Esperado no incidente: pares `upstream_token_refresh` → `upstream_unauthorized` com `upstreamStatus` 401 (ou 403).

```bash
SECRET_ID=$(terraform -chdir=infra/workload output -raw partner_token_secret_arn)
aws secretsmanager describe-secret --secret-id "$SECRET_ID" --query '{alterado: LastChangedDate, versoes: VersionIdsToStages}'
```

Se `LastChangedDate` é antigo, o token expirou. Se é recente, o valor gravado pode estar errado (com `Bearer`, aspas ou quebra no meio).

**Mitigação**: trocar o token seguindo [token-rotation.md](token-rotation.md). Não precisa deploy: a próxima chamada recebe 401, relê o segredo e usa o token novo. Validar com `curl -s -o /dev/null -w '%{http_code}\n' -H "X-API-Key: <chave do cofre>" "$URL/dispositivos"` (200) e o alarme voltando a OK em até 5 minutos.

Se o token novo também recebe 401: conferir `UPSTREAM_AUTH_HEADER` e `UPSTREAM_AUTH_SCHEME` (itens 3 e 4 de [open-questions.md](open-questions.md)) na task definition:

```bash
aws ecs describe-task-definition --task-definition $P-service \
  --query 'taskDefinition.containerDefinitions[0].environment[?starts_with(name, `UPSTREAM_`)]'
```

**Escalonamento**: se o portal do parceiro não emite token ou o token novo é recusado com o esquema correto, abrir chamado com o parceiro.

---

## 2. Parceiro com 5xx ou timeouts e circuit breaker aberto

**Sintoma**: `/dispositivos` responde **503** com `Retry-After: 30`, `type` `upstream-unavailable` (o parceiro falhou depois de 3 tentativas) ou `upstream-circuit-open` (o serviço nem chamou o parceiro). Latência alta antes de o circuito abrir.

**Alarmes**: `circuit-open`, `latency-p95`, `alb-5xx-rate`, `slo-burn-fast`/`slo-burn-slow`.

**Como confirmar**:

```
fields @timestamp, event, upstreamStatus, upstreamLatencyMs, errorType, transition
| filter event in ["upstream_call", "upstream_timeout", "upstream_retry", "upstream_failure", "circuit_open", "circuit_state_change"]
| stats count(*) as total by event, upstreamStatus, bin(5m)
| sort bin(5m) desc
```

```
fields upstreamLatencyMs
| filter event = "upstream_call"
| stats pct(upstreamLatencyMs, 50) as p50, pct(upstreamLatencyMs, 95) as p95, max(upstreamLatencyMs) as max by bin(5m)
```

`upstreamStatus` 5xx = erro do parceiro; `upstream_timeout` com `errorType` `HttpTimeoutException` = parceiro lento; `ConnectException`/`UnknownHostException` = rede ou DNS (ver NAT abaixo).

Saída pelo NAT saudável?

```bash
aws ec2 describe-nat-gateways --filter Name=tag:project,Values=casa-inteligente Name=tag:environment,Values=$ENV \
  --query 'NatGateways[].{id:NatGatewayId,estado:State,subnet:SubnetId}'
```

**Mitigação**:
- Problema no parceiro: nada a fazer do nosso lado além de não piorar. O circuit breaker já corta a carga (30 s aberto, depois 3 chamadas de teste). **Não** aumente retries nem timeouts durante o incidente (amplifica a carga no parceiro).
- Se for lentidão consistente e aceitável (p95 do parceiro entre 4 e 5 s): avaliar `UPSTREAM_READ_TIMEOUT` maior via PR (muda a task definition; deploy normal).
- Se o NAT estiver `failed`/`deleted`: o `terraform-deploy` com `layer: foundation` recria (o NAT é da camada foundation, ADR 023); no dev há um NAT só (ADR 008).

**Escalonamento**: abrir chamado com o parceiro com horário de início, taxa de erro e exemplos de `requestId`. Se um único incidente consumir mais de 20% do error budget, post-mortem ([slo.md](slo.md)).

---

## 3. Deploy falhou e voltou por rollback

**Sintoma**: execução do `terraform-deploy.yml` vermelha, com "Rollback executado" no resumo, **ou** o próprio ECS desfez o deploy (circuit breaker de deployment) e o `terraform apply` falhou esperando estabilidade.

**Alarmes**: geralmente nenhum, porque o rollback protege o tráfego. Pode haver `tasks-below-desired` ou `unhealthy-hosts` durante a tentativa.

**Como confirmar**:

```bash
aws ecs describe-services --cluster $CLUSTER --services $SERVICE \
  --query 'services[0].{deployments: deployments[].{td: taskDefinition, estado: rolloutState, motivo: rolloutStateReason, rodando: runningCount}, eventos: events[:10].message}'
aws ecs list-tasks --cluster $CLUSTER --service-name $SERVICE --desired-status STOPPED --query 'taskArns[:5]' --output text \
  | xargs -r aws ecs describe-tasks --cluster $CLUSTER --tasks --query 'tasks[].{motivo: stoppedReason, container: containers[0].reason, saida: containers[0].exitCode}'
```

```
fields @timestamp, level, message, error
| filter level in ["ERROR", "WARN"]
| sort @timestamp desc | limit 50
```

Causas comuns: aplicação não sobe (configuração; ex.: `API_KEY_SECRET_ID is required`), `/health` não responde dentro do `health_check_grace_period_seconds`, imagem inexistente (`CannotPullContainerError`).

**Mitigação**: o serviço já está na versão anterior. Corrigir no código, abrir PR, deixar o pipeline publicar de novo. Observação: depois de um rollback **pelo workflow**, o state do Terraform aponta para a revisão nova e o service roda a anterior; o próximo deploy da `main` reconcilia. Se precisar reconciliar sem código novo, rode o `deploy.yml` por `workflow_dispatch` num commit bom.

**Escalonamento**: autor do commit; se o rollback também falhou (service sem tasks saudáveis), tratar como cenário 4.

---

## 4. Tasks em crash loop ou encerradas por falta de memória

**Sintoma**: 5xx intermitentes ou `503` do próprio ALB; tasks reiniciando; `RunningTaskCount` < `DesiredTaskCount`.

**Alarmes**: `tasks-below-desired` (5 min seguidos), `unhealthy-hosts` (3 min).

**Como confirmar**:

```bash
aws ecs list-tasks --cluster $CLUSTER --service-name $SERVICE --desired-status STOPPED --output text --query 'taskArns[:10]' \
  | xargs -r aws ecs describe-tasks --cluster $CLUSTER --tasks \
    --query 'tasks[].{parou: stoppedAt, motivo: stoppedReason, container: containers[0].reason, saida: containers[0].exitCode}'
TG=$(aws elbv2 describe-target-groups --names $P-tg --query 'TargetGroups[0].TargetGroupArn' --output text)
aws elbv2 describe-target-health --target-group-arn "$TG" --query 'TargetHealthDescriptions[].{ip: Target.Id, estado: TargetHealth.State, motivo: TargetHealth.Reason}'
```

- `OutOfMemoryError` / `exitCode 3` (a JVM sai com `-XX:+ExitOnOutOfMemoryError`) ou `OutOfMemory` no motivo do container: memória.
- `Essential container in task exited` com erro de inicialização: configuração.
- `Task failed ELB health checks`: `/health` lento ou porta errada.

```
fields @timestamp, level, message, error
| filter level = "ERROR" or message like /OutOfMemory|Exception/
| sort @timestamp desc | limit 50
```

Memória no dashboard (painel "CPU e memória", série "Memória máxima").

**Mitigação**:
- Memória: subir `task_memory` (dev 1024 → 2048) no `terraform.tfvars`, PR, deploy. A JVM usa 75% da memória da task (`MaxRAMPercentage`), então o heap acompanha.
- Carga: confirmar se o autoscaling chegou no máximo (`max_capacity`) e subir o máximo.
- Configuração: corrigir e publicar; ou voltar a task definition anterior manualmente:

```bash
aws ecs update-service --cluster $CLUSTER --service $SERVICE --task-definition <família:revisão-anterior>
aws ecs wait services-stable --cluster $CLUSTER --services $SERVICE
```

**Escalonamento**: dono do serviço.

---

## 5. AccessDenied ao ler o segredo ou descriptografar com o KMS

**Sintoma**: `/dispositivos` responde **503** `credential-unavailable`.

**Alarme**: `casa-inteligente-<env>-secret-access-failure`.

**Como confirmar**:

```
fields @timestamp, event, secret, errorType, message
| filter event = "secret_access_failure"
| sort @timestamp desc | limit 20
```

- `secret` diz qual segredo falhou: `partner-token` (token do parceiro) ou `api-key` (chave dos clientes). O alarme é o mesmo para os dois.
- `errorType` `EmptySecret` ou `ResourceNotFoundException`: o segredo existe mas não tem valor (primeiro deploy) → gravar com [token-rotation.md](token-rotation.md). Com `api-key` vazio, `/dispositivos` responde 503 mesmo sem chave.
- `AccessDeniedException` / `SecretsManagerException`: permissão.
- `KmsException` / `DecryptionFailure`: chave.

```bash
TASK_ROLE=$P-task
aws iam get-role-policy --role-name $TASK_ROLE --policy-name read-partner-token --query 'PolicyDocument'
aws iam get-role --role-name $TASK_ROLE --query 'Role.PermissionsBoundary'
aws secretsmanager describe-secret --secret-id "$(terraform -chdir=infra/workload output -raw partner_token_secret_arn)" \
  --query '{arn: ARN, kms: KmsKeyId, apagado: DeletedDate}'
```

Pelo CloudTrail (eventos das últimas horas):

```bash
aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventName,AttributeValue=GetSecretValue --max-results 20 \
  --query 'Events[].{hora: EventTime, usuario: Username, erro: CloudTrailEvent}' --output json | grep -E '"hora"|errorCode' | head -40
```

Causas comuns: ARN do segredo mudou (segredo recriado) e a política aponta para o antigo; segredo marcado para exclusão (`DeletedDate`); CMK desabilitada ou agendada para exclusão; o permissions boundary não inclui a ação.

**Mitigação**: o `terraform-plan` (workflow, camada workload) mostra a diferença na política; aplicar pelo pipeline com `layer: workload`. Segredo agendado para exclusão: `aws secretsmanager restore-secret --secret-id <arn>`. CMK: `aws kms enable-key` ou `cancel-key-deletion`.

**Escalonamento**: dono da conta AWS se a causa for política fora do projeto (SCP, boundary alterado manualmente).

---

## 6. 5xx no ALB sem erros do parceiro

**Sintoma**: alarme de 5xx do ALB, mas `UpstreamFailures`, `CircuitOpen` e `UpstreamUnauthorized` estão em zero.

**Alarme**: `casa-inteligente-<env>-alb-5xx-rate`.

**Como confirmar**: separar 5xx gerados pelo ALB e pelos targets.

```bash
LB=$(aws elbv2 describe-load-balancers --names $P-alb --query 'LoadBalancers[0].LoadBalancerArn' --output text | sed 's#.*loadbalancer/##')
for m in HTTPCode_ELB_5XX_Count HTTPCode_ELB_502_Count HTTPCode_ELB_503_Count HTTPCode_ELB_504_Count HTTPCode_Target_5XX_Count; do
  printf "%-28s " $m
  aws cloudwatch get-metric-statistics --namespace AWS/ApplicationELB --metric-name $m --dimensions Name=LoadBalancer,Value=$LB \
    --start-time "$(date -u -d '-30 min' +%FT%TZ)" --end-time "$(date -u +%FT%TZ)" --period 1800 --statistics Sum --query 'Datapoints[0].Sum' --output text
done
```

- `ELB_503`: nenhum target saudável → cenário 4.
- `ELB_502`: o target fechou a conexão ou respondeu mal (task morrendo no meio da requisição; deploy sem drenagem; `deregistration_delay` menor que o tempo de resposta).
- `ELB_504`: target demorou mais que o `idle_timeout` (30 s) do ALB.
- `Target_5XX` sem eventos do parceiro: erro da própria aplicação (exceção não tratada) ou `credential-unavailable` (cenário 5).

```
fields @timestamp, status, path, durationMs, requestId, message
| filter event = "http_request" and status >= 500
| stats count(*) by status, path, bin(5m)
```

Com `enable_alb_access_logs = true` (prod), os access logs no S3 mostram `elb_status_code`, `target_status_code` e `error_reason` por requisição.

**Mitigação**: depende da causa: cenário 4 para targets não saudáveis; deploy em andamento: aguardar ou reverter (cenário 3); exceções da aplicação: rollback para a task definition anterior e correção por PR.

**Escalonamento**: dono do serviço.
