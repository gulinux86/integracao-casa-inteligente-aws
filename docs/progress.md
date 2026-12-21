# Progresso

## Mudança 01: base do repositório e state (`m01-base-do-repo-e-estado`)

- **Feito**: estrutura de pastas, `Makefile`, `.gitignore`, `.editorconfig`, `.pre-commit-config.yaml`, `.tflint.hcl`; `infra/bootstrap` com bucket de state endurecido, provedor OIDC opcional, role de plan (ReadOnlyAccess + Deny explícito de segredos), role de deploy limitada por prefixo e tags, permissions boundary obrigatório para roles dos ambientes; ADRs 001 a 004.
- **Verificado**: `terraform -chdir=infra/bootstrap init -backend=false && terraform -chdir=infra/bootstrap validate` (ok), `terraform fmt -check -recursive infra` (ok), `tflint --chdir=infra/bootstrap` (0 achados), `checkov -d infra/bootstrap` (104 passaram, 0 falharam, 3 suprimidos com justificativa).
- **Falta (usuário)**: `terraform -chdir=infra/bootstrap init && terraform -chdir=infra/bootstrap apply` com credenciais de administrador.

## Mudança 02: serviço do parceiro (`m02-servico-parceiro`)

- **Feito**: serviço Spring Boot 4.0.11 com `/dispositivos` e `/health`, token do Secrets Manager com cache e renovação após 401, Resilience4j (retry exponencial com jitter, circuit breaker), problem details, logs JSON com mascaramento, Dockerfile distroless não-root, compose com WireMock e 5 cenários; ADRs 005 e 006.
- **Verificado**:
  - `mvn -B verify` (no contêiner `maven:3.9-eclipse-temurin-21`): 26 testes, 0 falhas; JaCoCo 90,9% de linhas (mínimo 70%).
  - `docker build -t svc:test service`: 220 MB, usuário `65532:65532`.
  - `trivy image --severity CRITICAL,HIGH svc:test`: 0 CRITICAL; HIGH só em 2 pacotes do sistema sem correção publicada (`libexpat1`, `libuuid1`; 9 CVEs, recontadas na Mudança 07 e eliminadas na Mudança 09).
  - `hadolint`: sem achados.
  - `docker compose up -d` (com `SERVICE_PORT=18080`, porque a 8080 estava ocupada na máquina): `/health` → 200 `{"status":"UP"}`; `/dispositivos` → 200 com o corpo do stub; cenário 500 → 503 `application/problem+json` com `Retry-After: 30`; contêiner com `ReadonlyRootfs=true`, `CapDrop=[ALL]`; token falso ausente dos logs.
- **Falta (usuário)**: smoke test único contra a API real depois do deploy, para confirmar os itens 3 a 6 de `docs/open-questions.md`.

## Mudança 03: IaC da plataforma AWS (`m03-iac-plataforma-aws`)

- **Feito**: módulos `network`, `ecr`, `alb`, `ecs-service`, `secrets` (com README); raízes `envs/dev` (1 NAT, 1–2 tasks) e `envs/prod` (NAT por AZ, 2–6 tasks) com backend S3 `use_lockfile`; segredo sem versão no Terraform; execution role e task role separadas com permissions boundary; `docs/token-rotation.md`, `docs/checkov-findings.md`, `.trivyignore.yaml`; ADRs 007 a 011. Política de deploy do bootstrap sem `s3:*`.
- **Verificado**:
  - `terraform init -backend=false && terraform validate` em `envs/dev`, `envs/prod` e nos 5 módulos: ok.
  - `terraform fmt -check -recursive infra`: ok.
  - `tflint --recursive` (ruleset AWS 0.50.0): 0 achados.
  - `checkov -d infra --framework terraform`: 275 aprovados, 0 reprovados, 46 suprimidos com justificativa.
  - `trivy config --severity CRITICAL,HIGH --ignorefile .trivyignore.yaml .`: 0 achados.
- **Falta (usuário)**: `init` com `-backend-config`, `apply -target=module.ecr`, push da primeira imagem, `apply` completo do dev e gravação do token (`docs/ARCHITECTURE.md` e `docs/token-rotation.md`).

## Mudança 04: pipelines de CI/CD (`m04-pipelines-ci-cd`)

- **Feito**: `ci.yml`, `infra-plan.yml`, `deploy.yml`; `CODEOWNERS`, template de PR, Dependabot (Actions, Maven, Docker, Terraform); seção de CI/CD em `docs/ARCHITECTURE.md` com variáveis, checklist do GitHub e evidências; ADRs 012 e 013.
- **Verificado**:
  - `actionlint` 1.7.12 (com shellcheck): 0 achados.
  - Todas as actions de terceiros fixadas por SHA de 40 caracteres (`grep`); scanners por imagem fixada por digest.
  - Referências a segredos/variáveis: só `AWS_REGION`, `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN`, `TF_STATE_BUCKET`, `APPLY_ENABLED` (variáveis) e `INFRACOST_API_KEY` (segredo opcional), todas documentadas.
  - Nenhuma chave AWS nos workflows (`grep aws-access-key-id|AWS_SECRET_ACCESS_KEY`).
- **Só uma execução real prova**: comentário do plan no PR, aprovação do environment, smoke test e rollback (lista de evidências em `docs/ARCHITECTURE.md`).
- **Falta (usuário)**: criar o repositório no GitHub, configurar variáveis e o checklist, capturar as evidências.

## Mudança 05: observabilidade e SLO (`m05-observabilidade-e-slo`)

- **Feito**: módulo `observability` (8 metric filters a partir de `metric-filters.json`, SNS com e-mail opcional, 7 alarmes com link para o runbook, burn rate 14,4x e 6x como alarmes compostos, dashboard de SLIs), ligado em dev e prod; `scripts/check_metric_filters.py` no CI e no `make test`; `docs/slo.md`; ADRs 014 (tracing adiado) e 015.
- **Verificado**:
  - `terraform validate` no módulo, em dev e em prod: ok; `fmt -check`: ok; `tflint`: 0 achados.
  - `checkov -d infra --framework terraform`: 297 aprovados, 0 reprovados, 48 suprimidos com justificativa.
  - `trivy config` com `.trivyignore.yaml`: 0 achados (AWS-0095 do SNS aceito com justificativa).
  - `mvn -B verify` + `python3 scripts/check_metric_filters.py`: 90 linhas de log reais dos cenários WireMock; os 8 padrões casam (ex.: `UpstreamUnauthorized` 1 linha, `CircuitOpen` 2, `DevicesErrors` 7) e nenhum casa com evento proibido. Teste negativo: com um log só de `/health` o script sai com código 1.
  - `actionlint` depois do passo novo no `ci.yml`: 0 achados.
- **Falta (usuário)**: confirmar a assinatura de e-mail do SNS se `alarm_email` for definido; opcionalmente, conferir os padrões no console com "Test pattern" do CloudWatch Logs.
- **Tracing (Nível 3)**: não feito; ADR 014 com o caminho.

## Mudança 06: endurecimento e extras (`m06-hardening-e-extras`)

- **Feito**: RT08 completo: módulo `waf` (regras gerenciadas common e known bad inputs, limite de 300 req/5 min por IP com 429, logs com `x-api-key` e `authorization` redigidos; `enable_waf` true no prod, false no dev) e API key em `/dispositivos` (segundo segredo sem valor no Terraform, filtro com comparação em tempo constante, 401 sem detalhes, `/health` livre). Tabela de endurecimento e modelo de ameaças em `docs/ARCHITECTURE.md`. ADRs 016 (API key na aplicação, com API Gateway e Cognito/JWT como alternativas), 017 (WAF por ambiente) e 018 (blue/green não implementado, com caminho de migração).
- **Verificado**:
  - `mvn -B verify`: 38 testes, 0 falhas (novos: `ApiKeyFilterTest` com 7 casos, `ApiKeyIntegrationTest` com 4, guarda de configuração da API key); `check_metric_filters.py`: ok.
  - `terraform validate` em bootstrap, dev, prod e no módulo `waf`; `tflint`: 0 achados; `checkov`: 307 aprovados, 0 reprovados, 55 suprimidos com justificativa; `trivy config`: 0 achados.
  - Imagem reconstruída: `trivy image --severity CRITICAL --exit-code 1`: 0 CRITICAL.
- **Não feito (Nível 3)**: RT07 blue/green (ADR 018); tracing (ADR 014, Mudança 05).
- **Falta (usuário)**: cadastrar a API key (`docs/token-rotation.md`, seção "API key dos clientes").

## Mudança 07: documentação, runbook, custo e PDF (`m07-docs-runbook-custo-pdf`)

- **Feito**: `docs/ARCHITECTURE.md` completo (diagrama Mermaid + `docs/arquitetura.png`, fluxo, rede, segurança, CI/CD, observabilidade, resiliência, trade-offs, como subir, como destruir, construído x não construído, endurecimento, modelo de ameaças); `runbook.md` (6 cenários); `postmortem-simulado.md`; `custo-finops.md` (dev ~US$ 150/mês, prod ~US$ 273/mês em `sa-east-1`; ~39–41% menos em `us-east-1`; estimativas com fonte e data); `ai-usage-log.md`; `interview-notes.md`; README; ADRs 019 e 020 (20 ADRs no total); propósito nas 21 specs consolidadas; `scripts/check_docs.py`, `make docs-check` e job de documentação no CI; `make docs-pdf`.
- **Verificado**:
  - `make docs-check`: 103 arquivos `.md`, todos os links e âncoras resolvem (inclusive as âncoras do runbook citadas pelos alarmes) e nenhum marcador de pendência.
  - Mermaid renderiza (`minlag/mermaid-cli` → `docs/arquitetura.png`).
  - `make docs-pdf`: `dist/arquitetura-e-operacao.pdf` (~23 páginas, com o diagrama; sem caracteres faltando na fonte).
  - `openspec validate --specs`: 21 specs válidas. `actionlint`: 0 achados.
- **Correção**: a contagem de HIGH da imagem foi refeita (9 CVEs em 2 pacotes do sistema, todas sem correção publicada; 0 CRITICAL).

## Mudança 08: pipeline no modelo do `eks-terraform` (`m08-pipeline-padrao-eks-terraform`)

- **Feito**: `terraform-deploy.yml` (só `workflow_dispatch`, `dev` ou `prod`, gates `test`/`validate`/`security`, job único com environment, ECR no primeiro deploy, build só se a imagem não existe, plan salvo, smoke test e rollback); `terraform-plan.yml`; `_terraform-validate.yml`, `_security-scan.yml`, `security-scan.yml`, `lint.yml`; `ci.yml` com `upload-sarif`; `deploy.yml` e `infra-plan.yml` removidos; `backend.hcl` por ambiente; bootstrap com trust por environment e política de deploy em duas partes; ADR 021.
- **Aplicado na AWS (bootstrap)**: bucket de state, roles de plan e deploy, políticas `compute` e `support`, boundary. O provedor OIDC já existia na conta (`create_github_oidc_provider = false`). O primeiro apply falhou na política única (limite de 6.144 caracteres), o que motivou a divisão.
- **Configurado no GitHub**: repositório público; secrets `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN`, `TF_STATE_BUCKET`; variável `CODE_SCANNING_ENABLED`; environments `dev` e `prod` restritos à `main`, `prod` com revisor obrigatório; proteção da `main`.
- **Verificado**:
  - `actionlint`: 0 achados. `terraform fmt -check` e `validate` (bootstrap, dev, prod): ok.
  - `terraform plan` real do dev com o backend novo e credencial de leitura: 72 recursos a criar, sem erro.
  - Trust da role de deploy conferido na AWS: só `environment:dev` e `environment:prod`.
  - `gitleaks` no histórico e nos arquivos antes de tornar o repositório público: nenhum vazamento; o ID da conta não está em nenhum arquivo.
- **Falta (usuário)**: disparar o `terraform-deploy` no dev, cadastrar token e API key e capturar as evidências.

## Mudança 09: imagem sem CVEs HIGH (`m09-imagem-sem-cves-high`)

- **Feito**: runtime `gcr.io/distroless/cc-debian13:nonroot` com JRE 21 do `jlink`; teste de inicialização do contêiner no CI; gate do `trivy image` em HIGH e CRITICAL; ADR 006 atualizado.
- **Verificado** (pipeline do PR, 2026-12-17): `trivy image` com 0 achados nos 14 pacotes do sistema e em todos os jars; `/health` 200 e `/dispositivos` 503 com o parceiro inacessível, com raiz somente leitura e sem capabilities; hadolint, testes e demais checks verdes. Antes da mudança: 9 CVEs HIGH (`libexpat1`, `libuuid1`).

## Mudança 10: região `us-east-1` e `sub` imutável do OIDC (`m10-regiao-us-east-1-e-sub-imutavel`)

- **Feito**: trust das roles com os dois formatos de `sub`; região padrão `us-east-1` (bootstrap, ambientes, `backend.hcl`, workflows); ADR 022 substitui o ADR 003; custo, runbook, arquitetura e diagrama atualizados.
- **Aplicado na AWS**: trust das roles atualizado; bucket de state recriado em `us-east-1` (o de `sa-east-1`, vazio, foi apagado); secret `TF_STATE_BUCKET` atualizado.
- **Verificado**: o primeiro `terraform-deploy` falhou com `Not authorized to perform sts:AssumeRoleWithWebIdentity` (formato imutável do `sub`), sem criar nada; a reexecução foi cancelada antes de começar quando a região mudou. `terraform plan` real do dev em `us-east-1`: 72 recursos em `us-east-1a` e `us-east-1b`. Nenhum recurso do projeto em `sa-east-1` (Resource Groups Tagging API).

## Correções do primeiro deploy do dev (2026-12-17)

O primeiro `terraform-deploy` real expôs falhas que só aparecem na AWS:

- **Permissões da role de deploy** (bootstrap aplicado, conferido no simulador do IAM e no CloudTrail): criação de sub-rede, SG, route table, flow log e NAT também é autorizada no recurso "pai" (VPC, sub-rede, EIP), onde vale a tag que ele já tem; regras de SG são recursos `security-group-rule` com tag própria; o SG default precisa receber a tag do projeto; `PutCompositeAlarm` é autorizado contra `alarm:*` e contra o ARN do alarme, sem suporte à tag da requisição, então fica liberado em `alarm:*` (risco aceito: só alarmes compostos).
- **`/tmp` no Fargate**: o volume da task nascia `root 0755` e o Tomcat (usuário 65532) não criava `/tmp/tomcat`. O Dockerfile declara `VOLUME ["/tmp"]`, que faz o Fargate herdar o `1777` da imagem. O teste de inicialização do CI passou a montar `/tmp` como volume, igual ao Fargate, em vez de `tmpfs`.

- **Resultado** (2026-12-17): dev no ar em `us-east-1`, service estável com 1 task, target `healthy` no ALB, `/health` 200. `/dispositivos` responde 503 até o token e a API key serem cadastrados.
- **Rollback do workflow**: falhou ao tentar voltar para uma task definition já desativada pelo Terraform; o passo passou a conferir se a revisão anterior está `ACTIVE`.

## Mudança 11: contrato `POST` do parceiro (`m11-contrato-post-do-parceiro`)

- **Motivo** (2026-12-18): no primeiro smoke test com o token real, o parceiro respondeu 500 nas 3 tentativas. A documentação do parceiro confirmou `POST` com corpo JSON de paginação, `Authorization: Bearer` e validade máxima de 2 horas do token.
- **Mudou**: método padrão `POST`; `UPSTREAM_BODY` (padrão `{"tamanhoPagina":20,"pagina":1,"origem":"todos"}`); `UPSTREAM_RETRYABLE=true` para manter o retry na listagem; stubs e testes em `POST`, com teste do corpo e do `Content-Type` enviados.
- **Verificação**: `mvn verify` com 43 testes verdes; `terraform validate` em dev e prod.
- **Token**: troca manual, por decisão (`docs/token-rotation.md`, `docs/open-questions.md` item 11).

## Evidências e ID da conta fora do que é público (2026-12-18)

- **Evidências** em `docs/evidence/`: pipeline do PR #10 ao deploy, smoke test da API real, logs sem credenciais e estado do ambiente na AWS, com ID da conta, identificador do ALB e números de série mascarados.
- **Vazamento corrigido**: o comentário do `terraform plan` nos PRs e os logs do Actions mostravam o ID da conta em ARNs. Os workflows `terraform-plan`, `terraform-deploy` e `terraform-destroy` passaram a mascará-lo (`::add-mask::`), a removê-lo do comentário do plan e a mostrar só o nome da task definition nos resumos. Os comentários antigos dos PRs #7 a #10 foram apagados, porque o histórico de edição do GitHub guardava as versões com o ID.

## Destroy pelo pipeline (2026-12-18)

- **Permissão faltando**: o primeiro `terraform-destroy` apagou quase tudo e parou ao desassociar o EIP do NAT. O provider chama `ec2:DisassociateAddress` só com o ID da associação, e a AWS autoriza contra `*/*`, sem as tags do EIP; a condição por tag nunca casava. A role de deploy ganhou essa ação sem condição (risco aceito: desassociar qualquer EIP da conta, sem poder liberar nem associar). Bootstrap aplicado e conferido no simulador do IAM.
- **Bug na repetição**: o passo que desliga as proteções do ALB e do ECR fazia um apply mirando os módulos inteiros; repetido depois de um destroy parcial, ele recriou VPC, sub-redes, security group, target group e ECR. Os recursos recriados foram apagados no mesmo dia (state vazio, conferido na AWS). O passo agora mira só `aws_lb.this` e `aws_ecr_repository.this` quando eles existem no state e aborta se o plan criaria qualquer recurso.
- **Logs antigos**: os logs de 4 execuções de deploy anteriores ao mascaramento mostravam o ID da conta e foram apagados; uma varredura das 57 execuções do repositório não encontrou mais o ID.

## Mudança 12: camadas `foundation` e `workload` (`m12-camadas-foundation-e-workload`)

- **Motivo** (2026-12-21): o dono do projeto discordou de ter rede e aplicação na mesma raiz e no mesmo state por ambiente, e pediu a mesma separação do projeto `eks-terraform` (ADR 023).
- **Antes**: `infra/envs/{dev,prod}` (arquivos iguais), um state por ambiente (`<env>/terraform.tfstate`), módulos em `infra/modules/`, cluster ECS dentro do `ecs-service`; todo deploy planejava a VPC e o NAT.
- **Depois**: `infra/foundation` (rede e cluster ECS, state `foundation/<env>/...`) e `infra/workload` (ECR, segredos, WAF, ALB, service, observabilidade, state `workload/<env>/...`), com `environments/<env>/` e módulos dentro de cada camada. O workload lê o foundation por `terraform_remote_state` com `postcondition`; `scripts/check-layer-contract.sh` confere o contrato no CI. Workflows com a entrada `layer`; deploy foundation → workload, destroy na ordem inversa.
- **Sem migração**: o dev foi destruído antes da mudança. Bootstrap sem mudança. Nomes dos recursos iguais.
- **Verificação**: `terraform fmt`, `validate` e `tflint` nas duas raízes; `trivy config` sem achados novos; `actionlint` e `shellcheck`; script de contrato testado com uma saída removida (falha) e com o contrato certo (passa); `make docs-check`.

## Deploy em camadas, revisão e correções (2026-12-21)

- **Deploy**: primeiro ambiente com `foundation` e `workload` (`layer: both`): 25 recursos no foundation, 2 + 45 no workload. Um deploy anterior foi barrado pelo gate do gitleaks, que fora de PR varre todos os branches e pegou um falso positivo temporário num branch de trabalho; nada foi criado.
- **Smoke test**: 200, 401, 401 e 200 com os 3 dispositivos, repetido pelo operador; caminho da requisição conferido nos logs.
- **Alarme real**: `secret-access-failure` disparou com a API key ainda vazia e voltou sozinho depois que ela foi gravada. O log apontava "partner token" para o segredo errado: corrigido no PR #27 (campo `secret` com `partner-token` ou `api-key`, nunca o ARN), 46 testes, deploy só do workload.
- **Documentação**: resumo do PDF (`docs/arquitetura-e-operacao.md`, 5 páginas) com decisões por eixo, testes da API em três níveis e o procedimento completo; ADR 018 revisado com o blue/green nativo do ECS; evidência `docs/evidence/2026-12-21-camadas-e-smoke.md`.

## Estado final

As 12 mudanças estão implementadas, arquivadas e publicadas em `github.com/gulinux86/integracao-casa-inteligente-aws`. O bootstrap está aplicado; os ambientes são criados pelo `terraform-deploy`. O que depende da conta AWS e do GitHub está em "Como subir" (`docs/ARCHITECTURE.md`) e na lista de evidências da seção CI/CD.
