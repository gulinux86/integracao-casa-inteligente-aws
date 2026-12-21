# Registro de uso de IA

> **Como ler este arquivo.** As seções 1 a 4 foram escritas pelo assistente de IA que gerou o repositório e descrevem só o que aconteceu nas sessões de geração. A **seção 5 é reservada ao autor humano**, que deve registrar ali, com as próprias palavras, o que revisou, corrigiu ou rejeitou. Nenhuma correção humana foi inventada aqui.

## 1. Ferramentas e fluxo

- **Assistente**: Claude Code (modelo Claude Opus), num terminal Linux. Nas mudanças 01 a 07, sem credenciais AWS. A partir da 08, com as credenciais do autor no terminal, usadas para aplicar o bootstrap, rodar `terraform plan` e conferir recursos na conta. Os ambientes só foram criados e destruídos pelos workflows, disparados pelo autor.
- **Fluxo spec-driven com OpenSpec** (CLI 1.3.1): para cada uma das 12 mudanças, o assistente criou `proposal.md`, specs (requisitos com DEVE/SHALL e cenários QUANDO/ENTÃO), `design.md` e `tasks.md` em `openspec/changes/`, implementou, rodou as verificações, arquivou (`openspec archive`) e fez um commit local. As specs consolidadas ficam em `openspec/specs/`; o histórico, em `openspec/changes/archive/`.
- **Instrução de entrada**: um briefing escrito pelo autor (contexto do case, critérios, requisitos RT01–RT12, regras rígidas, decisões já tomadas e a lista das 7 primeiras mudanças). As mudanças 08 a 12 e as correções seguintes saíram de pedidos do autor e de falhas encontradas nas execuções reais. O texto do case não foi copiado para o repositório.
- **Entrega por PR**: a partir da mudança 08, cada mudança foi para um branch e um pull request, com os checks do CI; a `main` é protegida e os merges foram feitos pelo autor.

## 2. O que a IA fez, por mudança

| Mudança | Produzido | Verificado pela IA |
|---|---|---|
| 01 base e state | estrutura, Makefile, pre-commit, bootstrap (bucket, roles OIDC, boundary), ADRs 001–004 | `terraform validate`, `tflint`, `checkov` |
| 02 serviço | Spring Boot, resiliência, token em runtime, logs mascarados, Dockerfile, compose, ADRs 005–006 | `mvn verify` (26 testes), `trivy image`, `hadolint`, `docker compose` + `curl` |
| 03 IaC | 5 módulos, envs dev/prod, token-rotation, checkov-findings, ADRs 007–011 | `validate`, `fmt`, `tflint`, `checkov`, `trivy config` |
| 04 CI/CD | 3 workflows, CODEOWNERS, template de PR, Dependabot, ADRs 012–013 | `actionlint` |
| 05 observabilidade | módulo observability, script dos metric filters, slo.md, ADRs 014–015 | `validate`, `checkov`, script contra logs reais |
| 06 extras | WAF, API key, modelo de ameaças, ADRs 016–018 | `mvn verify` (38 testes), `validate`, `checkov`, `trivy` |
| 07 docs | arquitetura, runbook, post-mortem, custo, este arquivo, notas de entrevista, ADRs 019–020, PDF | links, Mermaid, `make docs-pdf`, busca de marcadores pendentes |
| 08 pipeline | workflows no modelo do repositório `eks-terraform` do autor (deploy por `workflow_dispatch`, environments `dev` e `prod`), `backend.hcl` por ambiente, trust OIDC por environment, ADR 021 | `actionlint`, `terraform plan` real do dev, trust conferido na AWS, `gitleaks` antes de tornar o repositório público |
| 09 imagem | runtime distroless Debian 13 com JRE do `jlink`, teste de inicialização do contêiner no CI, gate do `trivy` em HIGH | `trivy image` no CI do PR (0 achados) |
| 10 região | `us-east-1` e o formato imutável do `sub` do OIDC, ADR 022 (substitui o 003) | `terraform plan` real em `us-east-1`, Resource Groups Tagging API (nada em `sa-east-1`) |
| 11 parceiro | chamada em `POST` com corpo JSON, stubs e testes no novo contrato | `mvn verify` (43 testes), smoke test com o token real |
| 12 camadas | `infra/foundation` e `infra/workload` com state próprio, módulo `ecs-cluster`, contrato por `terraform_remote_state` com `postcondition`, `scripts/check-layer-contract.sh`, entrada `layer` nos workflows, ADR 023 | `fmt`, `validate`, `tflint`, `trivy config`, `actionlint`, `shellcheck`, script de contrato com caso de falha |
| depois da 11 | evidências em `docs/evidence/`, mascaramento do ID da conta nos workflows, correção do destroy (PRs #11 e #12), ajustes de documentação (PR #13) | execuções reais de deploy e destroy, varredura dos logs do Actions |

## 3. Correções que a própria IA fez durante a verificação

Registradas porque mostram onde a primeira versão estava errada e o que pegou o erro:

- **Imagem base**: a distroless Debian 12 tinha 2 CVEs CRITICAL (`zlib1g` sem correção, `libbrotli1`); trocada pela Debian 13 depois do `trivy image`.
- **Dependência transitiva**: o AWS SDK trazia `apache5-client` → `httpcore5` com 2 CVEs HIGH; excluído em favor do `url-connection-client`.
- **Mascaramento de log**: o `requestId` (UUID) era mascarado como se fosse token; percebido no `docker compose` e corrigido com teste.
- **Spring Boot 4**: `RestClient.Builder` não é mais autoconfigurado sem starter próprio; o health trazia grupos de probes do Kubernetes. Corrigidos pelos testes de integração.
- **Política de deploy**: `s3:*` nos buckets de log do ALB apontado pelo `trivy config`; trocado por ações explícitas.
- **Workflows**: um `run:` com `:` quebrava o YAML e havia avisos do shellcheck; corrigidos pelo `actionlint`.
- **Porta 8080 ocupada** na máquina de desenvolvimento: compose passou a aceitar `SERVICE_PORT`.

A partir da mudança 08, as execuções reais na AWS e no GitHub pegaram erros que as verificações locais não pegavam:

- **Política de deploy**: passou do limite de 6.144 caracteres de uma política gerenciada no primeiro apply do bootstrap; dividida em duas.
- **OIDC**: o primeiro deploy falhou com `Not authorized to perform sts:AssumeRoleWithWebIdentity`, porque o GitHub passou a usar um formato imutável no `sub`; o trust aceita os dois formatos.
- **Imagem**: a contagem da mudança 07 estava errada (9 CVEs HIGH, não 0); a mudança 09 trocou a base.
- **Permissões no primeiro deploy**: ações autorizadas no recurso "pai" ou sem suporte a tags (sub-rede, NAT, regras de SG, `PutCompositeAlarm`); conferidas no simulador do IAM e no CloudTrail.
- **`/tmp` no Fargate**: o Tomcat não iniciava porque o volume nascia `root 0755`; o Dockerfile declara `VOLUME ["/tmp"]` e o teste do CI monta `/tmp` como volume.
- **Smoke test e rollback**: o smoke test não esperava o fim do rollout e deu falso negativo; o rollback tentou voltar para uma task definition já inativa. Os dois passos foram corrigidos.
- **Contrato do parceiro**: o serviço chamava a listagem em `GET`, por suposição; o parceiro respondeu 500 com o token real e a mudança 11 passou para `POST`.
- **ID da conta**: aparecia em ARNs no comentário do `terraform plan` e nos logs do Actions; os workflows passaram a mascará-lo e os comentários e logs antigos foram apagados.
- **Bloco `check` na mudança 12**: a primeira versão usava um bloco `check` para recusar um state do foundation de outro ambiente; na revisão, a IA notou que `check` só gera aviso e trocou por um `postcondition` no `terraform_remote_state`, que reprova o plan.
- **Destroy**: parou ao desassociar o EIP do NAT (permissão autorizada sem as tags); repetido, recriou recursos pelo passo que desliga as proteções. Os recursos recriados foram apagados e o passo passou a abortar se o plan criaria algo.

## 4. Sugestões descartadas pela IA, com motivo

- **Actions oficiais do Trivy, gitleaks e checkov**: trocadas por imagens fixadas por digest para reduzir código de terceiros com acesso ao token do job (ADR 013).
- **Spring Boot 4.2** (mais recente): descartado porque o starter do Resilience4j 2.4.0 declara compatibilidade com a 4.0 (ADR 005).
- **Blue/green com CodeDeploy e tracing com ADOT**: avaliados e não feitos (ADRs 018 e 014).
- **Endpoints de interface no lugar do NAT**: mais caros neste tamanho e não eliminam o NAT (ADR 008).

## 5. Revisão humana (reservada ao autor)

> Seção deixada em aberto de propósito, para o autor registrar a revisão real. Sugestão de itens: o que leu linha a linha, o que mudou depois da geração, decisões em que discordou da IA, comandos que rodou na própria conta AWS e evidências capturadas em `docs/evidence/`.

| Data | Arquivo ou mudança | O que o revisor fez | Motivo |
|---|---|---|---|
| 2026-12-21 | Camadas do Terraform (mudança 12, ADR 023) | Discordou de rede e aplicação na mesma raiz e no mesmo state por ambiente (`infra/envs/<env>`, state `<env>/terraform.tfstate`, cluster dentro do `ecs-service`) e pediu a refatoração para `infra/foundation` (rede e cluster) e `infra/workload` (aplicação), cada uma com o próprio state, como no projeto `eks-terraform` do autor. Destruiu o dev antes, para não precisar migrar state | Manter o mesmo padrão do projeto `eks-terraform` |
