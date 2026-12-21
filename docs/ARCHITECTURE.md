# Arquitetura e operação

Serviço Java/Spring Boot que expõe `GET /dispositivos` (repassa a lista de dispositivos da conta na API do parceiro "Casa Inteligente") e `GET /health`, publicado na AWS em ECS Fargate atrás de um ALB, provisionado com Terraform e entregue por GitHub Actions com OIDC.

Resumo em poucas páginas (é o PDF da entrega): [arquitetura-e-operacao.md](arquitetura-e-operacao.md).

Documentos relacionados: [runbook](runbook.md) · [SLO](slo.md) · [custo e FinOps](custo-finops.md) · [troca do token](token-rotation.md) · [post-mortem simulado](postmortem-simulado.md) · [ADRs](adr/README.md) · [achados aceitos de scanners](checkov-findings.md) · [questões em aberto](open-questions.md) · [progresso](progress.md)

## Contexto e restrições

- A regra de negócio é mínima: o valor do case está em infraestrutura, segurança, CI/CD, observabilidade e clareza das decisões.
- O token do parceiro é temporário, expira e **nunca** pode aparecer em código, imagem, repositório, pipeline, logs ou state.
- O contrato da API do parceiro foi confirmado em 2026-12-18 (`POST` com corpo JSON de paginação, `Authorization: Bearer`, resposta `{"status", "data"}`), mas continua como configuração, e o JSON é repassado sem alteração, sem modelar campos ([open-questions.md](open-questions.md)).
- Região padrão `us-east-1` (ADR 022, que substitui o ADR 003). Dois ambientes, `dev` (aplicado) e `prod` (validado, não aplicado), com os mesmos módulos (ADR 019), em duas camadas com state próprio: `foundation` (rede e cluster) e `workload` (aplicação) (ADR 023).

## Diagrama

![Arquitetura](arquitetura.png)

Fonte Mermaid (também em [`arquitetura.mmd`](arquitetura.mmd); a imagem é gerada com `minlag/mermaid-cli`):

```mermaid
flowchart LR
  client([Cliente]) -->|HTTP/HTTPS + X-API-Key| waf
  subgraph aws [AWS us-east-1]
    waf[AWS WAF<br/>só prod] --> alb
    subgraph vpc [VPC 2 AZs]
      subgraph pub [Subnets públicas]
        alb[ALB<br/>health check /health]
        nat[NAT gateway<br/>1 dev / 1 por AZ prod]
      end
      subgraph priv [Subnets privadas]
        task1[Task Fargate AZ a<br/>Spring Boot, não-root,<br/>raiz somente leitura]
        task2[Task Fargate AZ b]
      end
      s3ep[Endpoint gateway S3]
    end
    alb -->|porta 8080, só do SG do ALB| task1
    alb --> task2
    task1 -->|443| nat
    task1 -->|GetSecretValue<br/>task role| sm[(Secrets Manager<br/>token + API key<br/>KMS)]
    task1 -->|logs JSON| cw[CloudWatch Logs<br/>metric filters, alarmes,<br/>dashboard de SLIs]
    cw --> sns[SNS e-mail]
    ecr[(ECR<br/>tags imutáveis, scan)] -.->|pull via execution role| task1
    ecr -.-> s3ep
  end
  nat -->|HTTPS| partner([API do parceiro<br/>Casa Inteligente])
  gh[GitHub Actions] -->|OIDC: role plan / deploy| aws
  gh -->|push imagem tag=SHA| ecr
  state[(S3 state<br/>lock nativo)] --- gh
```

## Fluxo de uma requisição

1. O cliente chama `GET /dispositivos` no DNS do ALB com `X-API-Key`. No prod, o WAF avalia antes (regras gerenciadas e limite por IP).
2. O ALB encaminha para uma task saudável numa das duas AZs (porta 8080, liberada só para o security group do ALB).
3. `RequestIdFilter` gera ou aceita o `X-Request-Id` e extrai o `traceId` de `X-Amzn-Trace-Id`. `ApiKeyFilter` compara a chave em tempo constante; sem chave válida, 401.
4. `PartnerClient` obtém o token do cache (300 s) ou do Secrets Manager (task role), chama o parceiro com timeout de 2 s para conectar e 5 s para ler, dentro de um circuit breaker e com até 3 tentativas com backoff exponencial e jitter (só em 5xx e timeout).
5. Se o parceiro responde 401/403, o cache é invalidado, o segredo é relido e a chamada é repetida uma vez.
6. Sucesso: o corpo do parceiro volta sem alteração. Falha: problem details (503 com `Retry-After` ou 502).
7. Cada etapa gera uma linha JSON no stdout → `awslogs` → CloudWatch Logs → metric filters → alarmes e dashboard.

`/health` responde pelo processo, sem chamar o parceiro nem ler segredo (ADR 011).

## Camadas do Terraform (ADR 023)

O Terraform é dividido em três camadas, no mesmo modelo do projeto `eks-terraform`. Cada camada tem o próprio state no bucket do bootstrap, com lock nativo do S3.

| Camada | Pasta | O que cria | State | Muda quando |
|---|---|---|---|---|
| bootstrap | `infra/bootstrap` | bucket de state, provedor OIDC, roles de plan e deploy, permissions boundary | local, aplicado à mão uma vez | quase nunca |
| foundation | `infra/foundation` | rede (`network`: VPC, sub-redes, NAT, endpoint S3, flow logs) e cluster ECS (`ecs-cluster`) | `foundation/<env>/terraform.tfstate` | raramente |
| workload | `infra/workload` | `ecr`, `secrets`, `waf`, `alb`, `ecs-service` (task definition, service, autoscaling, roles da task) e `observability` | `workload/<env>/terraform.tfstate` | a cada deploy da aplicação |

```
infra/
├── bootstrap/                    # state local
├── foundation/
│   ├── main.tf  outputs.tf       # outputs.tf = contrato lido pelo workload
│   ├── environments/{dev,prod}/  # backend.hcl + terraform.tfvars
│   └── modules/{network,ecs-cluster}
└── workload/
    ├── main.tf                   # terraform_remote_state do foundation (só leitura)
    ├── environments/{dev,prod}/
    └── modules/{ecr,secrets,waf,alb,ecs-service,observability}
```

- **Contrato**: o workload lê `vpc_id`, sub-redes e o cluster das saídas do foundation (`infra/foundation/outputs.tf`). `scripts/check-layer-contract.sh` confere no CI que toda saída usada existe, e um `postcondition` no `terraform_remote_state` reprova o plan se o state do foundation não existir ou for de outro ambiente.
- **Ordem**: deploy é foundation e depois workload; destroy é o inverso. O `terraform-destroy` recusa apagar o foundation enquanto o workload do ambiente tiver recursos.
- **Ganho**: um deploy da aplicação (`layer: workload`) não planeja nem altera rede ou cluster.

### Como estava e como ficou

| | Antes (até 2026-12-21) | Depois (ADR 023) |
|---|---|---|
| Raízes | `infra/envs/dev` e `infra/envs/prod`, arquivos iguais | `infra/foundation` e `infra/workload`, uma raiz por camada com `environments/<env>/` |
| State por ambiente | um: `<env>/terraform.tfstate` | dois: `foundation/<env>/...` e `workload/<env>/...` |
| Módulos | `infra/modules/*`, compartilhados | dentro da camada que os usa (`infra/<camada>/modules/*`) |
| Cluster ECS | dentro do módulo `ecs-service` | módulo `ecs-cluster`, no foundation |
| Rede e aplicação | no mesmo `apply`: todo deploy planejava a VPC e o NAT | applies separados; o workload só lê a rede |
| Workflows | entrada `environment` | entradas `environment` e `layer` (`foundation`, `workload`, `both`); plan e comentário por camada no PR |
| Nomes dos recursos | `casa-inteligente-<env>-*` | os mesmos |

A mudança foi feita com o dev destruído, então não houve migração de state.

## Rede

| Item | dev | prod |
|---|---|---|
| VPC | `10.20.0.0/16` | `10.30.0.0/16` |
| AZs | 2 | 2 |
| Subnets públicas (ALB, NAT) | 2 × `/24` | 2 × `/24` |
| Subnets privadas (tasks) | 2 × `/24` | 2 × `/24` |
| NAT gateways | 1 (custo) | 2 (um por AZ) |
| Endpoint de gateway S3 | sim (camadas do ECR sem passar pelo NAT) | sim |
| Flow logs | só `REJECT`, 14 dias | só `REJECT`, 30 dias |

Security groups: ALB aceita 80 (e 443 com certificado) da internet e só fala com as tasks na 8080; tasks aceitam só o ALB e só saem na 443; o security group padrão da VPC fica sem regras. Tasks sem IP público (ADR 008). HTTPS quando houver `certificate_arn` (ADR 009).

## Modelo de segurança

**Caminho do segredo**: operador → `put-secret-value` lendo de `/dev/stdin` → Secrets Manager (criptografado com `aws/secretsmanager` ou CMK) → `GetSecretValue` pela task role → memória da task (cache de 300 s) → cabeçalho da chamada HTTPS ao parceiro. O Terraform cria o segredo **sem versão**, então o valor nunca está no state nem no plan (ADR 010).

| Identidade | Pode | Não pode |
|---|---|---|
| Role `casa-inteligente-github-plan` (OIDC, `pull_request` e `main` sem environment) | ler a conta (`ReadOnlyAccess`), gravar só `*.tflock` no bucket de state | ler valores de segredo ou parâmetro (Deny explícito), ler objetos fora do bucket de state, escrever |
| Role `casa-inteligente-github-deploy` (OIDC, só environments `dev` e `prod`) | criar/alterar recursos com prefixo `casa-inteligente-<env>-` ou tag `project=casa-inteligente`; push no ECR do projeto | ler ou gravar valor de segredo (Deny); criar role sem o permissions boundary; anexar políticas gerenciadas (ADR 007) |
| Execution role da task | pull do ECR do ambiente, escrever no próprio log group | qualquer outra coisa |
| Task role | `GetSecretValue` nos dois segredos do ambiente (e `kms:Decrypt` via Secrets Manager, com CMK) | qualquer outra coisa; limitada também pelo boundary |

Fronteiras de rede: internet → (WAF) → ALB → tasks privadas → NAT → parceiro. Nenhuma porta administrativa, sem ECS Exec, sem bastion.

## CI/CD

O pipeline segue o mesmo modelo do projeto `eks-terraform`: deploy só manual, por ambiente; gates sem credencial reaproveitados entre pull request e deploy; um único job preso ao GitHub Environment; autenticação pela action compartilhada `gulinux86/ci-templates/.github/actions/aws-terraform-setup`. Actions de terceiros fixadas por SHA de commit, `permissions:` mínimas e acesso à AWS só por OIDC (nenhuma chave AWS em lugar nenhum).

| Workflow | Gatilho | O que faz |
|---|---|---|
| `ci.yml` | pull request, `workflow_dispatch`, chamado pelo `terraform-deploy.yml` | `mvn verify` com cache e resumo do JaCoCo; metric filters contra os logs dos testes; links da documentação; hadolint; gitleaks no diff do PR; `trivy fs` das dependências; build da imagem, teste de inicialização do contêiner e `trivy image` (**falha em HIGH ou CRITICAL**); SARIF para o code scanning quando habilitado |
| `_terraform-validate.yml` | reutilizável | contrato entre as camadas (`scripts/check-layer-contract.sh`); `fmt -check`, `init -backend=false`, `validate` e `tflint` em cada raiz, sem credencial |
| `_security-scan.yml` | reutilizável | `trivy config` e `checkov` como gate, sem credencial |
| `terraform-plan.yml` | pull request que altera `infra/**`; `workflow_dispatch` com escolha de ambiente | validação, depois a role **plan** (somente leitura, sem environment); `terraform plan -lock=false` de cada camada (foundation e workload) do dev, ou do ambiente escolhido, com a imagem em execução; um comentário por camada no PR, atualizado a cada push (o workload é pulado se o foundation do ambiente não estiver aplicado); Infracost das duas camadas se `INFRACOST_API_KEY` existir |
| `security-scan.yml` | pull request que altera `infra/**` | chama o `_security-scan.yml` |
| `lint.yml` | pull request que altera workflows | actionlint e shellcheck, binários baixados com checksum conferido |
| `terraform-destroy.yml` | só `workflow_dispatch`: `environment`, `layer` (`foundation`, `workload` ou `both`) e `confirm` (o nome do ambiente digitado) | job único com `environment: <ambiente>` e a role **deploy**; workload primeiro (desliga as proteções contra exclusão, `plan -destroy -out`, apply do plan salvo), depois o foundation, que é recusado se o workload ainda tiver recursos; lista o que sobrou com a tag do ambiente; não toca no bootstrap |
| `terraform-deploy.yml` | só `workflow_dispatch`: `environment` (`dev` ou `prod`), `layer` (`foundation`, `workload` ou `both`, padrão) e `image_tag` opcional | gates `test` (`ci.yml`), `validate` e `security`; depois um job `deploy` com `environment: <ambiente>`: role **deploy**; foundation com `plan -out` e apply do plan salvo; no workload, cria o ECR se for o primeiro deploy, build e push só se a imagem ainda não existe (tag = SHA), `plan -out`, apply do plan salvo, smoke test e rollback para a task definition anterior se algo falhar |

Nada é aplicado no merge: o disparo manual do `terraform-deploy` é a chave. Para promover ao prod a mesma imagem testada no dev, dispare com `environment: prod` e `image_tag` igual ao SHA do deploy do dev.

Segurança do deploy (ADR 012): deploy rolling do ECS com circuit breaker e rollback automático (`deployment_circuit_breaker { enable = true, rollback = true }`), `wait_for_steady_state` no Terraform, smoke test pós-deploy (`/health` = 200 e a revisão primária em execução é a do plan, com `rolloutState = COMPLETED`) e rollback explícito pelo workflow. Grupo de concorrência `terraform-<ambiente>` sem cancelamento: dois applies do mesmo ambiente nunca rodam juntos.

### Secrets e variáveis do GitHub

O repositório é público. Os ARNs das roles e o bucket de state são secrets porque contêm o ID da conta; nenhum arquivo do repositório o contém. Configure em **Settings → Secrets and variables → Actions**.

| Nome | Tipo | Valor | Usado por |
|---|---|---|---|
| `AWS_PLAN_ROLE_ARN` | secret | saída `plan_role_arn` do bootstrap | `terraform-plan.yml` |
| `AWS_DEPLOY_ROLE_ARN` | secret | saída `deploy_role_arn` do bootstrap | `terraform-deploy.yml` |
| `TF_STATE_BUCKET` | secret | saída `state_bucket_name` do bootstrap | `terraform-plan.yml`, `terraform-deploy.yml` |
| `INFRACOST_API_KEY` | secret (opcional) | chave gratuita do Infracost | `terraform-plan.yml` |
| `CODE_SCANNING_ENABLED` | variável | `true` com code scanning disponível (repositório público ou GHAS) | `ci.yml`, `security-scan.yml` |

A região (`us-east-1`) fica fixa nos workflows e em `infra/<camada>/environments/<env>/backend.hcl`. O token do parceiro **não** é secret do GitHub: o pipeline nunca o vê.

### Checklist de configuração do GitHub (manual, uma vez)

- [x] **Branch protection na `main`**: exigir pull request (0 aprovações: com um único mantenedor, o GitHub não deixa o autor aprovar o próprio PR; com um segundo revisor, subir para 1 e exigir CODEOWNERS); descartar aprovações em novos commits; conversas resolvidas; bloquear force push e exclusão.
- [x] **Checks obrigatórios** na `main`: `Build e testes (Maven)`, `Lint do Dockerfile (hadolint)`, `Segredos no diff (gitleaks)`, `Dependências (trivy fs)`, `Imagem e scan (trivy image)`, `Documentação (links, âncoras, pendências)`.
- [x] **Environment `dev`**: "Deployment branches" = Selected branches, só `main`.
- [x] **Environment `prod`**: o mesmo, mais revisores obrigatórios. A política de branches é o que impede um branch de declarar o environment e obter o claim em que a role de deploy confia.
- [ ] **Actions → General**: "Workflow permissions" = Read repository contents; desmarcar "Allow GitHub Actions to create and approve pull requests"; exigir aprovação para workflows de colaboradores externos.
- [ ] **Code security**: habilitar Dependabot alerts e security updates, secret scanning e push protection; code scanning recebe os SARIF do Trivy.
- [x] Secrets e variável da tabela acima.

### O que só uma execução real prova (evidências para `docs/evidence/`)

`actionlint` e a revisão estática provam sintaxe, pinagem e permissões. Os comportamentos abaixo só aparecem rodando no GitHub com a conta AWS:

| Evidência | Como capturar |
|---|---|
| Execução verde do `ci.yml` em um PR | Print da aba Checks do PR |
| Comentário do `terraform plan` no PR (e atualização após novo push) | Print do comentário |
| Merge na `main` sem nenhum apply | Lista de execuções do Actions depois do merge |
| Aprovação do environment `prod` | Print da tela "Review deployments" |
| Smoke test verde e imagem usada | Resumo da execução do `terraform-deploy.yml` |
| Rollback | Fazer um deploy com `/health` quebrado de propósito em um branch de teste e mostrar o resumo "Rollback executado" |
| Achados no Security → Code scanning | Print da lista de alertas do Trivy |
| Alarme disparando e voltando sozinho | Histórico do alarme e o log que o causou (em 2026-12-21: `secret-access-failure` com a API key vazia) |

O que já foi capturado está em [`docs/evidence/`](evidence/README.md); o que falta, e por quê, na seção "Ainda sem evidência" de lá.

## Observabilidade

- **Logs**: JSON com `timestamp`, `level`, `message`, `requestId`, `traceId`, `event`, `upstreamStatus`, `upstreamLatencyMs` e, nos eventos de segredo, `secret` (`partner-token` ou `api-key`); credenciais mascaradas. Retenção 14 dias (dev) e 30 (prod).
- **Métricas**: nativas do ALB e do ECS, Container Insights, e 8 métricas dos metric filters (`infra/workload/modules/observability/metric-filters.json`), com padrões testados no CI contra logs reais (ADR 015).
- **Alarmes** (SNS por e-mail; cada descrição tem link para o [runbook](runbook.md)): 5xx do ALB, p95 de latência, token expirado, circuit breaker aberto, falha ao ler segredo, tasks abaixo do desejado, hosts não saudáveis e burn rate do SLO em duas janelas.
- **Dashboard** `casa-inteligente-<env>-slis` e **SLO** de 99,5% em 30 dias ([slo.md](slo.md)).
- **Tracing**: não implementado; correlação por `requestId`/`traceId` (ADR 014).

## Resiliência

| Falha | Comportamento |
|---|---|
| Parceiro lento | Timeout de leitura de 5 s; até 3 tentativas com backoff exponencial e jitter; 503 com `Retry-After` |
| Parceiro com 5xx contínuo | Circuit breaker abre com 50% de falhas em 20 chamadas; 503 imediato por 30 s; 3 chamadas de teste no meio-aberto |
| Token expirado | Releitura do segredo e nova tentativa uma vez; alarme específico; troca sem deploy |
| Perda de uma AZ | Tasks e subnets em 2 AZs; prod com NAT por AZ; ALB multi-AZ |
| Task morre | ECS repõe; ALB tira do target group pelo health check |
| Pico de carga | Autoscaling por CPU (60%) e por requisições por target |
| Deploy ruim | Circuit breaker de deployment com rollback + smoke test com rollback pelo workflow (ADR 012) |
| Encerramento da task | Graceful shutdown do Spring, `stopTimeout` de 30 s, `deregistration_delay` de 20 s |

## Trade-offs

| Decisão | Ganho | Custo aceito |
|---|---|---|
| ECS Fargate em vez de EKS (ADR 002) | Sem cluster para operar, sem taxa de control plane | Menos portabilidade e ecossistema |
| 1 NAT no dev (ADR 008) | ~US$ 68/mês a menos | Saída depende de uma AZ no dev |
| HTTP sem domínio (ADR 009) | Funciona sem domínio | Tráfego cliente → ALB sem TLS até haver certificado |
| Segredo lido em runtime (ADR 010) | Troca sem deploy; valor fora do state | Chamada paga ao Secrets Manager (com cache) |
| Rolling + smoke test em vez de blue/green (ADRs 012 e 018) | Sem segundo target group, listener rules nem mudança no IAM do bootstrap | Sem troca atômica, teste antes da troca nem canário |
| API key na aplicação (ADR 016) | Simples, sem serviço extra | Chave compartilhada; JWT seria melhor |
| Metric filters em vez de SDK de métricas (ADR 015) | Sem dependência nem chamadas pagas | Formato do log vira contrato |
| `us-east-1` (ADR 022) | ~40% mais barato que `sa-east-1`; mesma região dos outros projetos da conta | Latência maior até a API brasileira do parceiro; dados fora do Brasil |
| Camadas `foundation` e `workload` com state próprio (ADR 023) | Deploy da aplicação não toca rede nem cluster; mesmo modelo do `eks-terraform` | Dois states por ambiente, ordem obrigatória de apply e destroy, contrato de saídas a manter |

## Como subir (comandos do usuário)

Pré-requisitos: Terraform >= 1.10, AWS CLI v2, Docker, credenciais AWS de administrador **no seu terminal** (perfil ou SSO), repositório no GitHub `gulinux86/integracao-casa-inteligente-aws`.

1. **Bootstrap** (uma vez; state local):

   ```bash
   cd infra/bootstrap
   # confira terraform.tfvars: owner, github_owner, create_github_oidc_provider (false se a conta já tem o provedor OIDC do GitHub)
   terraform init
   terraform plan -out=tfplan
   terraform apply tfplan
   terraform output                      # state_bucket_name, plan_role_arn, deploy_role_arn
   cd ../..
   ```

2. **GitHub**: secrets, variável e checklist da seção [CI/CD](#cicd).

3. **Ambiente dev**: Actions → `terraform-deploy` → Run workflow → `environment: dev`, `layer: both`, `image_tag` vazio. O workflow aplica o foundation (rede e cluster) e depois o workload: no primeiro deploy cria o repositório ECR, publica a imagem do commit e aplica o resto. Para inspecionar o ambiente localmente (cada camada tem o próprio `init`; `-reconfigure` ao trocar de ambiente):

   ```bash
   ENV=dev
   BUCKET=$(terraform -chdir=infra/bootstrap output -raw state_bucket_name)
   for layer in foundation workload; do
     terraform -chdir=infra/$layer init -reconfigure \
       -backend-config=environments/$ENV/backend.hcl -backend-config="bucket=$BUCKET"
   done
   terraform -chdir=infra/foundation output
   terraform -chdir=infra/workload output
   ```

4. **Segredos** (o serviço responde 503 `credential-unavailable` até isso): token do parceiro e API key, conforme [token-rotation.md](token-rotation.md).

5. **Smoke test** (a única chamada manual à API real):

   ```bash
   URL=$(terraform -chdir=infra/workload output -raw service_url)
   curl -s "$URL/health"                                         # {"status":"UP"}
   curl -s -o /dev/null -w '%{http_code}\n' "$URL/dispositivos"   # 401 (sem chave)
   curl -s -H "X-API-Key: <chave do cofre>" "$URL/dispositivos"  # JSON do parceiro
   ```

   Confirme os itens 3 a 6 de [open-questions.md](open-questions.md) com esse resultado.

6. **Prod** (opcional): `terraform-deploy` com `environment: prod` e `image_tag` = SHA já publicado no dev; o job espera a sua aprovação.

7. **Alarmes por e-mail** (opcional): `alarm_email = "voce@exemplo.com"` em `infra/workload/environments/dev/terraform.tfvars`, aplicar (`layer: workload`) e confirmar o e-mail da AWS.

## Como destruir (na ordem)

1. Não dispare o `terraform-deploy` durante a destruição (nada aplica sozinho; o destroy usa o mesmo grupo de concorrência e espera um deploy em andamento terminar).
2. Ambiente: Actions → `terraform-destroy` → Run workflow → `environment: dev`, `layer: both` e `confirm: dev`. O workflow confere a confirmação e destrói o workload primeiro (desliga as proteções contra exclusão do ALB e do ECR, relevantes no prod, gera o `plan -destroy` e aplica o plan salvo), depois o foundation, e lista no resumo o que sobrou com a tag do ambiente. Com `layer: foundation` sozinho, o workflow recusa se o workload ainda tiver recursos. No `prod`, o job também espera a aprovação do environment. O bootstrap não é tocado: o próximo deploy usa o mesmo bucket e as mesmas roles.

   No dev, o ECR é apagado com as imagens (`ecr_force_delete = true`), os segredos são apagados na hora (`secret_recovery_window_days = 0`) e o ALB não tem proteção contra exclusão. No **prod**, as proteções do ALB e do ECR são desligadas pelo próprio workflow, e os segredos ficam 30 dias em exclusão agendada: para reutilizar o nome antes disso, `aws secretsmanager delete-secret --secret-id <arn> --force-delete-without-recovery`.

3. Bucket de state (o bootstrap tem `prevent_destroy` e versionamento de propósito):

   ```bash
   BUCKET=$(terraform -chdir=infra/bootstrap output -raw state_bucket_name)
   aws s3api list-object-versions --bucket "$BUCKET" --output json \
     --query '{Objects: Versions[].{Key: Key, VersionId: VersionId}}' > /tmp/versions.json
   aws s3api delete-objects --bucket "$BUCKET" --delete file:///tmp/versions.json
   aws s3api list-object-versions --bucket "$BUCKET" --output json \
     --query '{Objects: DeleteMarkers[].{Key: Key, VersionId: VersionId}}' > /tmp/markers.json
   aws s3api delete-objects --bucket "$BUCKET" --delete file:///tmp/markers.json
   ```

   (Se algum dos arquivos tiver `"Objects": null`, não há nada daquele tipo; pule o `delete-objects` correspondente.)

4. Bootstrap: apague o bloco `lifecycle { prevent_destroy = true }` de `aws_s3_bucket.state` em `infra/bootstrap/main.tf` (decisão consciente) e rode:

   ```bash
   terraform -chdir=infra/bootstrap destroy
   ```

   Se `create_github_oidc_provider = false`, o provedor OIDC pré-existente não é tocado. Com CMK (`use_customer_managed_kms = true`), a chave fica 30 dias em exclusão agendada.

5. Conferência final (nada com a tag do projeto deve sobrar):

   ```bash
   aws resourcegroupstaggingapi get-resources --region us-east-1 --tag-filters Key=project,Values=casa-inteligente \
     --query 'ResourceTagMappingList[].ResourceARN'
   ```

## O que foi construído e o que não foi

| Item | Estado | Onde |
|---|---|---|
| RT01 contêiner multi-stage, não-root, ECR | construído | `service/Dockerfile`, módulo `ecr` |
| RT02 VPC, ECS Fargate, ALB em Terraform | construído | `infra/foundation` (rede, cluster), `infra/workload` (ALB, service), ADR 023 |
| RT03 CI/CD com testes, scan, plan no PR, deploy | construído | `.github/workflows` |
| RT04 Secrets Manager + KMS, leitura em runtime, IAM mínimo | construído | módulo `secrets`, `SecretsManagerTokenProvider` |
| RT05 logs estruturados, métricas, alarmes | construído | módulo `observability` |
| RT06 2 AZs, health checks, autoscaling | construído | módulos `network`, `alb`, `ecs-service` |
| RT09 dashboard, SLIs, SLO, burn rate | construído | módulo `observability`, [slo.md](slo.md) |
| RT10 timeouts, retry com backoff, circuit breaker | construído | `PartnerClient`, `application.yml` |
| RT11 custo e FinOps | construído | [custo-finops.md](custo-finops.md) |
| RT12 runbook e post-mortem simulado | construído | [runbook.md](runbook.md), [postmortem-simulado.md](postmortem-simulado.md) |
| Segurança de deploy (rolling + circuit breaker + smoke test + rollback) | construído | `terraform-deploy.yml`, ADR 012 |
| RT08 WAF com rate limit e API key | construído | módulo `waf`, `ApiKeyFilter` (ADRs 016, 017) |
| RT07 blue/green ou canary | **em parte**: rollback automático (circuit breaker, smoke test, workflow), sem troca blue/green; o nativo do ECS seria o caminho, com ganho pequeno para 1–2 tasks | ADRs 012 e 018 |
| Tracing OpenTelemetry/X-Ray | **não construído**: custo do sidecar e um único salto; correlação por logs | ADR 014 |
| HTTPS | **condicional**: pronto, depende de domínio e certificado | ADR 009 |
| Fargate ARM64 | **preparado, não ativado**: falta build multi-arquitetura no CI | [custo-finops.md](custo-finops.md) |
| Escala agendada a zero no dev | **não construído**: destruir o dev economiza mais | [custo-finops.md](custo-finops.md) |

## Endurecimento da task e da imagem

| Controle | Onde | Estado |
|---|---|---|
| Usuário não-root (`65532`) | Dockerfile e task definition (`user`) | feito |
| Sistema de arquivos raiz somente leitura, só `/tmp` gravável | `readonlyRootFilesystem = true` + volume `tmp` | feito |
| Todas as capabilities do Linux removidas | `linuxParameters.capabilities.drop = ["ALL"]` | feito |
| Sem modo privilegiado | `privileged = false` (o Fargate também não permite) | feito |
| `initProcessEnabled` (reaproveita zumbis, repassa sinais) | task definition | feito |
| Limites de recursos | CPU e memória da task; `-XX:MaxRAMPercentage=75` e `ExitOnOutOfMemoryError` na JVM; `ulimit nofile` | feito |
| `no-new-privileges` | `security_opt` no compose | feito localmente; **no Fargate não existe** (`dockerSecurityOptions` só vale para EC2). Mitigação equivalente: usuário não-root, nenhuma capability (sem `CAP_SETUID`), imagem distroless sem binários setuid nem shell |
| Imagem sem shell, sem gerenciador de pacotes | distroless `cc-debian13` com JRE do `jlink`, 0 HIGH/CRITICAL no Trivy | feito |
| Sem ECS Exec | `enable_execute_command = false` | feito (ligar temporariamente exige mudança revisada) |
| Logs sem segredos | formatter com mascaramento, WAF com campos redigidos | feito |

## Modelo de ameaças (resumo)

| Ativo | Ponto de entrada | Ameaça | Mitigação |
|---|---|---|---|
| Token do parceiro | Secrets Manager, memória da task | Vazamento por log, imagem, repositório, state ou pipeline | Segredo sem versão no Terraform; leitura só pela task role com ARN exato; Deny explícito de `GetSecretValue` nas roles do GitHub; formatter que mascara; gitleaks no CI e no pre-commit |
| Token do parceiro | Chamada HTTPS ao parceiro | Interceptação | TLS até o parceiro; saída só na 443 pelo NAT |
| Dados da conta (`/dispositivos`) | ALB público | Acesso não autorizado | `X-API-Key` com comparação em tempo constante (ADR 016); WAF no prod |
| Disponibilidade | ALB público | Abuso de volume, bots | WAF com limite por IP (prod); autoscaling com teto; circuit breaker protege o parceiro |
| Disponibilidade | Parceiro | Lentidão ou queda em cascata | Timeouts, retry com jitter limitado, circuit breaker, `/health` independente |
| Conta AWS | GitHub Actions | Workflow malicioso ou action comprometida assume role | OIDC com `sub` exato (PR e `main` para plan, environments `dev`/`prod` para deploy); actions por SHA; permissões mínimas; aprovação do environment; boundary nas roles criadas |
| Conta AWS | Role de deploy | Escalada de privilégio via IAM | Escrita só no prefixo/tag do projeto; `CreateRole`/`PutRolePolicy` só com o permissions boundary (ADR 007) |
| State do Terraform | Bucket S3 | Leitura ou corrupção | Bucket privado, só TLS, SSE-KMS, versionado, `prevent_destroy`; sem segredos no state |
| Imagem | ECR | Imagem trocada ou vulnerável | Tags imutáveis, scan no push, Trivy no CI falhando em CRITICAL, deploy por SHA |
| Tasks | Rede | Movimento lateral | Subnets privadas sem IP público; SG aceita só o ALB; SG padrão fechado; flow logs de rejeições |
