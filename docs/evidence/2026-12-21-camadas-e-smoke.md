# Deploy em camadas, smoke test e alarme real no dev (2026-12-21)

Primeiro ambiente criado com as camadas `foundation` e `workload` (ADR 023), depois do destroy do layout antigo. `$URL` é `http://casa-inteligente-dev-alb-<ID>.us-east-1.elb.amazonaws.com`; o ID da conta aparece como `***` nos logs do Actions. O token do parceiro e a API key não aparecem em nenhum lugar desta página.

## 1. Deploys

| Execução | Entradas | Resultado |
|---|---|---|
| [50879629567](https://github.com/gulinux86/integracao-casa-inteligente-aws/actions/runs/50879629567) | `dev`, `layer: both` | **Falhou no gate** `gitleaks`, antes de qualquer credencial AWS: fora de PR o gitleaks varre todos os branches, e um branch de trabalho tinha, por alguns minutos, um falso positivo (`curl-auth-header`). Nada foi criado |
| [50880858170](https://github.com/gulinux86/integracao-casa-inteligente-aws/actions/runs/50880858170) | `dev`, `layer: both` | Verde. Foundation: `Plan: 25 to add` e apply. Workload: ECR criado no primeiro deploy (2 recursos) e depois `Plan: 45 to add` e apply. Smoke test verde |
| [50885400409](https://github.com/gulinux86/integracao-casa-inteligente-aws/actions/runs/50885400409) | `dev`, imagem nova (correção do log, PR #27) | Verde. Só o workload mudou: `Plan: 1 to add, 1 to change, 1 to destroy` (task definition, revisão 10); rollout `COMPLETED` e `/health` 200 na primeira tentativa |

Estado depois do primeiro deploy: service `ACTIVE` com 1 de 1 task e rollout `COMPLETED`, target `healthy` no ALB, segredos do token e da API key criados **sem valor**. Cada camada com o próprio state no bucket: `foundation/dev/terraform.tfstate` e `workload/dev/terraform.tfstate`.

## 2. Smoke test da API

API key gerada com `openssl rand` e gravada direto no Secrets Manager pela entrada padrão; token do parceiro gravado pelo operador da mesma forma (Contas → Token Temporário). Comandos em `docs/arquitetura-e-operacao.md`, seção 7.3.

| # | Requisição | Esperado | Obtido |
|---|---|---|---|
| 0 | `GET /dispositivos` logo depois do deploy, com o segredo da API key vazio | 503 `credential-unavailable` | 503 `credential-unavailable` |
| 1 | `GET /health` | 200 `{"status":"UP"}` | 200 |
| 2 | `GET /dispositivos` sem `X-API-Key` | 401 `unauthorized` | 401 |
| 3 | `GET /dispositivos` com chave inválida | 401 `unauthorized` | 401 |
| 4 | `GET /dispositivos` com a chave válida | 200 com o JSON do parceiro | 200, 3 dispositivos, 2,4 s; repetido pelo operador (1,8 s) e depois do segundo deploy (2,6 s) |

Os testes 1 a 3 também foram repetidos pelo operador no próprio terminal, com o mesmo resultado (`X-Request-Id` `9f309c9a-…`, `4e32e2d6-…`, `acf8a9ae-…`).

## 3. Caminho da requisição nos logs

Teste 4, `X-Request-Id` `e45a6a20-46aa-4ba3-8c20-a433d5ff5694`, no log group `/casa-inteligente/dev/service`:

| Evento | Campos |
|---|---|
| `secret_loaded` | token lido do Secrets Manager |
| `upstream_call` | `upstreamStatus` 200, `upstreamLatencyMs` 2005 |
| `http_request` | `status` 200, `durationMs` 2096, `path` `/dispositivos` |

Quase todo o tempo é do parceiro. Uma busca nos logs dos 15 minutos seguintes não encontrou o token.

## 4. Alarme disparado de verdade

O teste 0 fez o serviço tentar ler a API key sem valor. O alarme da cadeia log → metric filter → alarme funcionou sem intervenção:

| Horário (UTC) | Fato |
|---|---|
| 19:38:56 | log `secret_access_failure`, `errorType` `ResourceNotFoundException` |
| 19:39:28 | `casa-inteligente-dev-secret-access-failure` de `OK` para `ALARM` |
| 19:40:47 | API key gravada |
| 19:46:28 | alarme de volta a `OK`, sem falhas novas no período |

Os outros 10 alarmes não dispararam. O e-mail não foi enviado porque `alarm_email` não está configurado no dev.

O log desse episódio dizia `could not read partner token`, embora o segredo vazio fosse o da API key. Corrigido no PR #27: os eventos ganharam o campo `secret` (`partner-token` ou `api-key`, nunca o ARN). Depois do deploy 50885400409:

```text
{event: secret_loaded, secret: api-key,       message: "secret api-key loaded from Secrets Manager"}
{event: secret_loaded, secret: partner-token, message: "secret partner-token loaded from Secrets Manager"}
```
