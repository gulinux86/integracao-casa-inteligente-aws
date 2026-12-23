# Arquitetura e operação: integração Casa Inteligente na AWS

Serviço Java 21 / Spring Boot com `GET /dispositivos`, que devolve sem alteração a lista de dispositivos da conta na API da plataforma Casa Inteligente, e `GET /health`. Roda em **ECS Fargate atrás de um ALB**, é provisionado com **Terraform** e entregue por **GitHub Actions com OIDC**. O token do parceiro fica só no **Secrets Manager** e é lido em tempo de execução.

Repositório: <https://github.com/gulinux86/integracao-casa-inteligente-aws>. Este documento é o resumo; o detalhe de cada tema está nos documentos citados, todos no repositório.

## 1. Diagrama

![Arquitetura](arquitetura.png)

Caminho de uma requisição: cliente → (WAF, no prod) → ALB em sub-redes públicas → task Fargate em sub-rede privada, em 2 AZs → NAT → API do parceiro. O token é lido do Secrets Manager pela task role; os logs JSON vão para o CloudWatch, onde viram métricas, alarmes e dashboard. Não há porta administrativa, ECS Exec nem bastion.

## 2. Componentes

| Camada | O que tem |
|---|---|
| Serviço | Spring Boot, imagem multi-stage com runtime distroless, usuário não-root, raiz somente leitura, sem capabilities. Timeouts, retry com backoff e jitter, circuit breaker (Resilience4j). API key em `/dispositivos` |
| Rede | VPC com 2 AZs, sub-redes públicas (ALB, NAT) e privadas (tasks), 1 NAT no dev e 1 por AZ no prod, endpoint S3, flow logs |
| Computação | ECS Fargate, autoscaling por CPU e por requisições, circuit breaker de deploy com rollback |
| Segredos | Secrets Manager com KMS; o Terraform cria o segredo **sem valor**, então o token nunca está no state, no plan, na imagem nem no repositório |
| Observabilidade | Logs JSON com credenciais mascaradas, metric filters, alarmes com link para o runbook (5xx, latência, token expirado, circuit breaker aberto, falha ao ler segredo, tasks e hosts não saudáveis, burn rate do SLO), dashboard de SLIs e SLO de 99,5% em 30 dias |
| Proteção | WAF com regras gerenciadas e limite por IP (prod), API key validada em tempo constante |

## 3. Infraestrutura como código

O Terraform tem três camadas, cada uma com o próprio state remoto (S3 com lock nativo, criptografado), no mesmo modelo do projeto `eks-terraform`:

| Camada | Conteúdo | State |
|---|---|---|
| `infra/bootstrap` | bucket de state, provedor OIDC, roles de plan e deploy, permissions boundary | local, aplicado uma vez |
| `infra/foundation` | rede e cluster ECS | `foundation/<env>/terraform.tfstate` |
| `infra/workload` | ECR, segredos, WAF, ALB, service ECS, observabilidade | `workload/<env>/terraform.tfstate` |

O workload só lê as saídas do foundation (`terraform_remote_state`); um script confere esse contrato no CI. Os ambientes `dev` e `prod` usam o mesmo código, com `environments/<env>/terraform.tfvars` diferentes. Só o dev é aplicado; o prod é validado em todo PR.

## 4. Pipeline (GitHub Actions)

- **Pull request**: build e testes (Maven, 46 testes com WireMock), hadolint, gitleaks, `trivy fs`, build da imagem com `trivy image` (falha em HIGH ou CRITICAL), `fmt`/`validate`/`tflint`, `trivy config` e `checkov`, e o **`terraform plan` de cada camada comentado no PR**, com uma role somente leitura.
- **Deploy** (`terraform-deploy`, só manual): escolhe ambiente e camada; repete os gates; build e push da imagem com tag = SHA do git; `plan -out` e apply do plan salvo; smoke test e rollback para a task definition anterior se algo falhar. O prod exige aprovação no GitHub Environment.
- **Destroy** (`terraform-destroy`, só manual): confirmação digitada; destrói workload e depois foundation.
- **Credenciais**: só OIDC, sem chave AWS. A role de deploy só é emitida para jobs presos ao environment e só cria recursos com o prefixo do projeto e o permissions boundary.

## 5. Principais decisões

Organizadas pelos eixos de avaliação do case. Cada uma tem um ADR em `docs/adr/`, com as alternativas descartadas. **[autor]** marca as decisões tomadas pelo autor na revisão; as demais foram propostas pela IA e revisadas pelo autor.

### Infraestrutura e arquitetura

- **ECS Fargate em vez de EKS** [autor] (ADR 002). Um serviço só: sem control plane pago, upgrades nem add-ons. *Trade-off*: menos portabilidade; EKS faria sentido com muitos serviços e um time de plataforma.
- **Camadas `foundation` e `workload`, cada uma com state próprio** [autor] (ADR 023). Menor *blast radius*: um deploy da aplicação não toca rede nem cluster. Manutenção mais fácil, plans menores e locks independentes. *Trade-off*: ordem obrigatória de apply e destroy, e um contrato de saídas conferido no CI.
- **State no S3 com lock nativo** (ADR 004). Versionado, criptografado, sem tabela DynamoDB. O bootstrap tem state local para não depender do bucket que ele mesmo cria.
- **Região `us-east-1`** [autor] (ADR 022). Região padrão da conta e ~40% mais barata que `sa-east-1`. *Trade-off*: latência maior até a API do parceiro e dados fora do Brasil.
- **Tasks privadas em 2 AZs; 1 NAT no dev, 1 por AZ no prod** (ADR 008). *Trade-off*: no dev, a saída para a internet depende de uma AZ.

### Segurança

- **Token como segredo sem valor no Terraform, lido em runtime** (ADR 010). Nunca aparece no state, no plan, na imagem, no repositório nem no pipeline; a troca não exige deploy. *Trade-off*: chamada paga ao Secrets Manager, com cache de 5 minutos.
- **OIDC sem chaves AWS, roles separadas e permissions boundary** (ADR 007). A role de plan só lê; a de deploy só é emitida para jobs presos a um environment e só cria recursos do projeto, sempre com o boundary.
- **Imagem distroless, não-root e com raiz somente leitura** (ADRs 006 e 013). O scan da imagem reprova o pipeline em HIGH ou CRITICAL; exceção só com justificativa e prazo (`.trivyignore.yaml`, `docs/checkov-findings.md`).
- **API key na aplicação; WAF só no prod** (ADRs 016 e 017). *Trade-off*: chave compartilhada (JWT seria melhor); dev sem WAF por custo.

### CI/CD

- **Deploy só manual, por ambiente e camada, com plan salvo e aprovação no prod** [autor] (ADR 021). Nada aplica no merge; mesmo modelo do `eks-terraform`.
- **Rolling com circuit breaker, smoke test e rollback, em vez de blue/green** (ADRs 012 e 018). *Trade-off*: sem troca atômica nem canário.

### Observabilidade e confiabilidade

- **`/health` sem chamar o parceiro** (ADR 011). Uma queda do parceiro não faz o ALB reciclar as tasks em loop.
- **Timeout, retry com backoff e jitter e circuit breaker** (ADR 005). Protege o serviço e o parceiro quando a API está lenta ou fora.
- **Métricas por metric filters nos logs JSON** (ADR 015). Sem SDK nem chamadas pagas. *Trade-off*: o formato do log vira contrato, testado no CI.
- **Tracing distribuído não implementado** (ADR 014). Há um único salto; a correlação é por `requestId`.

### Custo e escopo

- **`prod` não provisionado e dev destruído fora de uso** [autor] (ADR 019). Estimativa mensal em `us-east-1`: dev ~US$ 92 e prod ~US$ 162, dominados por NAT, ALB e IPv4. O enunciado aceita plan com evidências no lugar do ambiente.
- **Troca do token manual** [autor]. O token dura até 2 horas; a troca manual facilita os testes, sem depender de um endpoint de renovação não verificado.
- **Só o que o enunciado pede** [autor]. Mínimos RT01–RT05 completos; extras RT06, RT08, RT10, RT11 e RT12 entregues; RT07 e RT09 em parte (sem blue/green e sem tracing).

## 6. Como subir

Pré-requisitos: Terraform >= 1.10, AWS CLI v2 e credenciais de administrador no terminal (só para o bootstrap).

1. **Bootstrap** (uma vez):

   ```bash
   terraform -chdir=infra/bootstrap init
   terraform -chdir=infra/bootstrap apply
   terraform -chdir=infra/bootstrap output   # state_bucket_name, plan_role_arn, deploy_role_arn
   ```

2. **GitHub**: secrets `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN` e `TF_STATE_BUCKET` com essas saídas; environments `dev` e `prod` restritos à `main`, `prod` com revisor.
3. **Ambiente**: Actions → `terraform-deploy` → `environment: dev`, `layer: both`. Cria rede e cluster, depois ECR, imagem, ALB e service.
4. **Segredos**: gerar o token na plataforma (**Contas → Token Temporário**) e gravá-lo lendo da entrada padrão, para não ficar no histórico do shell; o mesmo para a API key dos clientes:

   ```bash
   aws secretsmanager put-secret-value --secret-id <arn do segredo> --secret-string file:///dev/stdin
   ```

5. **Teste**: os procedimentos estão na seção 7.

## 7. Testes da API

Três níveis, do mais barato ao que usa a API real. Teste de carga, retry e timeout só contra o mock: o enunciado proíbe carga na API real da Casa Inteligente.

### 7.1 Automatizados, a cada pull request e deploy

- `mvn -B verify`: 46 testes. Os de integração sobem um WireMock no lugar do parceiro e cobrem sucesso, lista vazia, 401 com releitura do token, 5xx com retry, timeout, circuit breaker e API key; os unitários cobrem, entre outros, o mascaramento de credenciais nos logs e o mapeamento dos erros. Cobertura mínima de 70% de linhas (JaCoCo).
- Teste de inicialização do contêiner no CI, com as mesmas restrições da task (raiz somente leitura, sem capabilities): `/health` 200 e `/dispositivos` 503 sem parceiro.
- Smoke test no fim do `terraform-deploy`: espera o rollout terminar, confere que a revisão em execução é a do plan, exige `/health` 200 e registra `/dispositivos` sem chave (401 esperado). Se falhar, o workflow faz rollback.

### 7.2 Local, com o parceiro simulado (sem credencial real)

Requer Docker. `make local-up` sobe o serviço e o WireMock; localmente a API key não é exigida e o token é falso. Para trocar o comportamento do parceiro, suba com `UPSTREAM_PATH`:

```bash
make local-up
curl -i localhost:8080/health
curl -i localhost:8080/dispositivos
UPSTREAM_PATH=/cenarios/500/produtos/listar-dispositivos/v1 docker compose up -d   # troca o cenário
make local-down
```

| Cenário (`UPSTREAM_PATH`) | Parceiro simulado | Resposta esperada do serviço |
|---|---|---|
| padrão | 200 com dispositivos fictícios | 200, corpo do parceiro sem alteração |
| `/cenarios/vazio/...` | 200 `[]` | 200 `[]` |
| `/cenarios/401/...` | 401 | relê o token e tenta uma vez; depois 502 `upstream-auth-failed` |
| `/cenarios/500/...` | 500 | 3 tentativas com backoff; 503 `upstream-unavailable` com `Retry-After` |
| `/cenarios/500/...`, repetido | 500 seguidos | circuit breaker abre: 503 `upstream-circuit-open` imediato por 30 s |
| `/cenarios/lento/...` | 200 depois de 8 s | timeout de leitura de 5 s; 503 `upstream-unavailable` |

Os erros seguem *problem details* (`application/problem+json`, campo `type` com `urn:casa-inteligente:problem:<tipo>`), e toda resposta traz `X-Request-Id`, que aparece nos logs.

### 7.3 No ambiente AWS (dev), contra a API real

Procedimento usado nos smoke tests de 2026-12-18 e de 2026-12-21, este já com as camadas `foundation` e `workload` (evidências em `docs/evidence/`). Só os comandos ficam aqui: a URL real, o token e a API key nunca vão para o repositório, para o pipeline nem para este documento. O token é gravado lendo da entrada padrão, então não aparece na tela, no histórico do shell nem na lista de processos. A API key é lida para uma variável e não é impressa; ela aparece na lista de processos só enquanto o `curl` roda, por isso o teste é feito na máquina do operador.

**1. Variáveis do ambiente e URL do ALB**

```bash
export AWS_REGION=us-east-1
P=casa-inteligente-dev
URL="http://$(aws elbv2 describe-load-balancers --names "$P-alb" \
  --query 'LoadBalancers[0].DNSName' --output text)"
```

**2. Token do parceiro** (gerado na plataforma em Contas → Token Temporário; dura no máximo 2 horas)

```bash
aws secretsmanager put-secret-value --secret-id "$P-partner-token" \
  --secret-string file:///dev/stdin
# cole o token, Enter, depois Ctrl+D
```

**3. API key dos clientes** (gerar só na primeira vez; depois, só ler)

```bash
openssl rand -base64 32 | tr -d '\n' | aws secretsmanager put-secret-value \
  --secret-id "$P-api-key" --secret-string file:///dev/stdin
KEY=$(aws secretsmanager get-secret-value --secret-id "$P-api-key" \
  --query SecretString --output text)        # fica na variável, não é impressa
```

**4. Chamadas e retorno da API** (só o teste 4 chega à API real do parceiro)

```bash
# 1. Saúde do serviço (não chama o parceiro)
curl -s -i "$URL/health"

# 2 e 3. Sem chave e com chave inválida (os dois devem dar 401)
curl -s -i "$URL/dispositivos"
BAD_KEY=chave-invalida-de-teste
curl -s -i -H "X-API-Key: $BAD_KEY" "$URL/dispositivos"

# 4. Retorno da API: cabeçalhos na tela (via stderr) e só o JSON no jq
curl -s -D /dev/stderr -H "X-API-Key: $KEY" "$URL/dispositivos" | jq .

# só o status HTTP e o tempo da chamada
curl -s -o /dev/null -w 'HTTP %{http_code} | %{time_total}s\n' \
  -H "X-API-Key: $KEY" "$URL/dispositivos"

# 5. Limpa a chave da sessão do shell
unset KEY
```

O teste 4 mostra os números de série reais da conta de teste: em prints e evidências, mascare-os (só os 4 últimos caracteres, como em `docs/evidence/`).

**5. Respostas esperadas** (obtidas em 2026-12-18 e confirmadas em 2026-12-21)

| # | Requisição | Resposta |
|---|---|---|
| 1 | `GET /health` | `200`, corpo `{"status":"UP"}`, sem chamar o parceiro |
| 2 | `GET /dispositivos` sem `X-API-Key` | `401` `unauthorized` (`problem+json`, corpo abaixo) |
| 3 | `GET /dispositivos` com chave inválida | `401`, o mesmo corpo do teste 2 |
| 4 | `GET /dispositivos` com a chave válida | `200`, o JSON do parceiro sem alteração (3 dispositivos da conta de teste), `Cache-Control: no-store`, em 2 a 2,5 s (quase todo o tempo é do parceiro) |

Corpo do 401 (testes 2 e 3):

```json
{"type": "urn:casa-inteligente:problem:unauthorized", "title": "Não autorizado",
 "status": 401, "detail": "Credencial ausente ou inválida."}
```

Toda resposta traz `X-Request-Id`, que liga a chamada à linha de log.

**6. Se algo der errado**

| Situação | Resposta esperada | O que fazer |
|---|---|---|
| Segredo da API key ainda sem valor (logo depois do primeiro deploy) | 503 `credential-unavailable` em `/dispositivos`, mesmo sem chave | gerar a API key (passo 3) |
| Segredo do token ainda sem valor | 503 `credential-unavailable` com a chave válida | gravar o token (passo 2) |
| Token expirado (até 2 h) | 502 `upstream-auth-failed` e alarme `upstream-unauthorized` | gerar outro em Contas → Token Temporário e repetir o passo 2 (seção 8) |
| API do parceiro fora ou lenta | 503 `upstream-unavailable` ou `upstream-circuit-open` | `docs/runbook.md`, cenário 2 |

Para conferir nos logs (CloudWatch Logs Insights, log group `/casa-inteligente/dev/service`): `fields @timestamp, event, status, upstreamStatus, upstreamLatencyMs, requestId | sort @timestamp desc | limit 20`.

## 8. Troca do token

O token expira em no máximo 2 horas. A troca é manual, por decisão: gerar um token novo em Contas → Token Temporário e repetir o passo 4 da seção 6. Não precisa de deploy: a aplicação guarda o token em cache por 5 minutos e, ao receber 401 do parceiro, relê o segredo e repete a chamada uma vez. O alarme `upstream-unauthorized` avisa quando o token venceu. Procedimento completo em `docs/token-rotation.md`.

## 9. Como destruir

1. Actions → `terraform-destroy` → `environment: dev`, `layer: both`, `confirm: dev`. Destrói o workload e depois o foundation, e lista no resumo o que sobrou com a tag do ambiente.
2. Para remover tudo, inclusive o bootstrap: esvaziar o bucket de state (com as versões), retirar o `prevent_destroy` do bucket e rodar `terraform -chdir=infra/bootstrap destroy`. Passo a passo em `docs/ARCHITECTURE.md`.
3. Conferência final:

   ```bash
   aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=casa-inteligente
   ```

## 10. Onde está o detalhe

| Tema | Documento |
|---|---|
| Arquitetura completa, rede, IAM, modelo de ameaças | `docs/ARCHITECTURE.md` |
| 23 decisões registradas | `docs/adr/` |
| Incidentes: diagnóstico e mitigação | `docs/runbook.md` |
| Post-mortem simulado (token expirado) | `docs/postmortem-simulado.md` |
| SLIs, SLO e burn rate | `docs/slo.md` |
| Custo e FinOps | `docs/custo-finops.md` |
| Evidências de execução real | `docs/evidence/` |
| Uso de IA (SDD com OpenSpec) | `docs/ai-usage-log.md`, `openspec/` |
