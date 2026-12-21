# Notas para a entrevista (60 minutos)

## Roteiro do walkthrough (20 minutos)

| Min. | Tema | Mostrar |
|---|---|---|
| 0–2 | Problema e prioridades: proxy simples, nota vem de plataforma; Nível 1 e 2 completos, Nível 3 com WAF/API key e ADRs para o resto | `README.md`, tabela "O que foi construído" em `ARCHITECTURE.md` |
| 2–5 | Arquitetura: ALB → Fargate privado em 2 AZs → NAT → parceiro; por que Fargate e não EKS | diagrama, ADR 002 |
| 5–8 | Segredo de ponta a ponta: sem versão no Terraform, `put-secret-value` via stdin, task role com ARN exato, cache + releitura após 401, troca sem deploy | `infra/workload/modules/secrets/main.tf`, `SecretsManagerTokenProvider`, `token-rotation.md` |
| 8–11 | IaC: camadas bootstrap, foundation (rede e cluster) e workload (aplicação), cada uma com state próprio e `use_lockfile`; contrato entre as camadas; permissions boundary, tags | `infra/`, ADRs 004, 007 e 023 |
| 11–14 | CI/CD: PR com plan comentado (role só leitura), deploy manual por ambiente (modelo do `eks-terraform`), aprovação no prod, plan salvo, smoke test e rollback | `.github/workflows/`, ADR 012 |
| 14–17 | Observabilidade: logs JSON → metric filters testados no CI → alarmes com runbook → dashboard e SLO com burn rate | `metric-filters.json`, `check_metric_filters.py`, `slo.md` |
| 17–19 | Resiliência e incidente: timeouts, retry, circuit breaker, `/health` independente; post-mortem simulado | `PartnerClient`, `runbook.md`, `postmortem-simulado.md` |
| 19–20 | Custo e próximos passos: NAT domina o dev, ARM64, destruir o dev; JWT, HTTPS, blue/green | `custo-finops.md` |

## Perguntas prováveis

1. **Por que ECS Fargate e não EKS?** Um serviço só; EKS traria control plane pago, upgrades, controller de ALB e IRSA/Pod Identity sem nada que o case avalie. EKS faria sentido com muitos serviços, time de plataforma, GitOps/mesh/operadores ou portabilidade (ADR 002).
2. **Como o token nunca vaza?** Terraform cria o segredo sem versão (nada no state/plan); valor gravado via `/dev/stdin`; só a task role lê, por ARN; roles do GitHub têm Deny de `GetSecretValue`; o formatter mascara cabeçalhos/Bearer/JWT/strings longas, com teste provando; gitleaks no CI e no pre-commit.
3. **O token expira. O que acontece?** 401 → cache invalidado → releitura → nova tentativa uma vez. Se continuar 401: 502 sem detalhes, `event=upstream_unauthorized`, alarme "TOKEN EXPIRADO" com link para o runbook. Troca sem deploy (TTL de 5 min ou na hora pela releitura).
4. **Por que `/health` não chama o parceiro?** Senão uma queda do parceiro faria o ALB marcar todas as tasks como não saudáveis e o ECS reciclá-las em loop; o 503 controlado com `Retry-After` vira 503 do ALB (ADR 011).
5. **Como o pipeline evita aplicar algo não revisado?** nada aplica no merge; o deploy é disparado à mão, passa por gates sem credencial, o environment `prod` exige revisor, e o job aplica exatamente o `plan -out` que acabou de gerar; se o state mudou, o Terraform recusa o plan velho. Concorrência sem cancelamento.
6. **E se o deploy quebrar?** Circuit breaker do ECS volta sozinho; `wait_for_steady_state` faz o apply falhar; o smoke test confere revisão e `/health` e chama `update-service` para a anterior. O state fica à frente, e o próximo deploy reconcilia.
7. **A role de deploy pode virar admin?** Não: escrita só em recursos com prefixo/tag do projeto; `CreateRole`/`PutRolePolicy` exigem o permissions boundary; sem `AttachRolePolicy`; `PassRole` só para `ecs-tasks` e `vpc-flow-logs` (ADR 007).
8. **Por que retry não piora uma queda do parceiro?** No máximo 3 tentativas, só idempotente, só 5xx/timeout, backoff exponencial com jitter, e o circuit breaker por dentro do retry corta tudo quando a taxa de falha passa de 50%.
9. **De onde vem o SLO de 99,5% e por que ele depende do parceiro?** 216 min de budget por mês; serviços em série multiplicam disponibilidade, então não dá para prometer mais que o parceiro. Burn rate 14,4x (1h e 5min) pagina, 6x (6h e 30min) abre ticket.
10. **Onde está o dinheiro?** No dev, ~69% é NAT + ALB + IPv4 (fixo por hora). Ações: 1 NAT fora do prod, destruir o dev fora de uso, ARM64 (~20% no Fargate), retenção curta de logs. A região é `us-east-1` (ADR 022): ~40% mais barata que `sa-east-1`, ao custo de latência maior até o parceiro e dados fora do Brasil.
11. **Por que separar foundation e workload?** Menor *blast radius*: com states separados, um deploy só do workload não planeja nem altera VPC, NAT ou cluster. Manutenção: a rede e o cluster mudam pouco, a aplicação muda a cada deploy, e cada camada é revisada e aplicada separadamente, com plans menores e locks independentes. Mesmo padrão do `eks-terraform`. Custo: ordem obrigatória (foundation antes no deploy, depois no destroy) e um contrato de saídas, conferido no CI por `scripts/check-layer-contract.sh` (ADR 023).

## Treino de incidente ao vivo: os três primeiros comandos

Pressupõe as variáveis do início do [runbook](runbook.md) (`P`, `CLUSTER`, `SERVICE`, `URL`).

| Cenário | Sintoma dado | 1º | 2º | 3º |
|---|---|---|---|---|
| 1. Token expirado | 502 `upstream-auth-failed`, alarme `upstream-unauthorized` | Logs Insights: `filter event in ["upstream_token_refresh","upstream_unauthorized"]` | `aws secretsmanager describe-secret --secret-id <arn> --query LastChangedDate` | `aws secretsmanager put-secret-value --secret-id <arn> --secret-string file:///dev/stdin` (com o token novo do portal) |
| 2. Parceiro fora / circuito aberto | 503 `upstream-unavailable`/`circuit-open`, latência alta | Logs Insights: `stats count(*) by event, upstreamStatus, bin(5m)` sobre eventos `upstream_*` e `circuit_*` | Logs Insights: `pct(upstreamLatencyMs, 95)` de `upstream_call` | `aws ec2 describe-nat-gateways --filter Name=tag:project,Values=casa-inteligente` (descartar problema nosso de saída) |
| 3. Deploy revertido | `terraform-deploy.yml` vermelho, "Rollback executado" | `aws ecs describe-services --cluster $CLUSTER --services $SERVICE --query 'services[0].deployments'` | `aws ecs describe-tasks` das tasks `STOPPED` (motivo e exit code) | Logs Insights: `filter level in ["ERROR","WARN"]` |
| 4. Crash loop / OOM | `tasks-below-desired`, `unhealthy-hosts` | `aws ecs describe-tasks` das `STOPPED` (`stoppedReason`, `exitCode` 3 = OOM da JVM) | `aws elbv2 describe-target-health --target-group-arn <tg>` | Dashboard: "Memória máxima" e Logs Insights por `OutOfMemory` |
| 5. AccessDenied no segredo | 503 `credential-unavailable`, alarme `secret-access-failure` | Logs Insights: `filter event = "secret_access_failure"` (ver `secret` e `errorType`) | `aws iam get-role-policy --role-name $P-task --policy-name read-partner-token` | `aws secretsmanager describe-secret --secret-id <arn> --query '{kms: KmsKeyId, apagado: DeletedDate}'` |
| 6. 5xx no ALB sem erro do parceiro | alarme `alb-5xx-rate`, métricas do parceiro zeradas | `aws cloudwatch get-metric-statistics` de `HTTPCode_ELB_502/503/504_Count` e `HTTPCode_Target_5XX_Count` | `aws elbv2 describe-target-health` | Logs Insights: `filter event = "http_request" and status >= 500 \| stats count(*) by status, path` |
