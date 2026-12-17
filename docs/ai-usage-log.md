# Registro de uso de IA

> **Como ler este arquivo.** As seções 1 a 4 foram escritas pelo assistente de IA que gerou o repositório e descrevem só o que aconteceu nas sessões de geração. A **seção 5 é reservada ao autor humano**, que deve registrar ali, com as próprias palavras, o que revisou, corrigiu ou rejeitou. Nenhuma correção humana foi inventada aqui.

## 1. Ferramentas e fluxo

- **Assistente**: Claude Code (modelo Claude Opus), num terminal Linux, sem credenciais AWS.
- **Fluxo spec-driven com OpenSpec** (CLI 1.3.1): para cada uma das 7 mudanças, o assistente criou `proposal.md`, specs (requisitos com DEVE/SHALL e cenários QUANDO/ENTÃO), `design.md` e `tasks.md` em `openspec/changes/`, implementou, rodou as verificações, arquivou (`openspec archive`) e fez um commit local. As specs consolidadas ficam em `openspec/specs/`; o histórico, em `openspec/changes/archive/`.
- **Instrução de entrada**: um briefing escrito pelo autor (contexto do case, critérios, requisitos RT01–RT12, regras rígidas, decisões já tomadas e a lista das 7 mudanças). O texto do case não foi copiado para o repositório.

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

## 3. Correções que a própria IA fez durante a verificação

Registradas porque mostram onde a primeira versão estava errada e o que pegou o erro:

- **Imagem base**: a distroless Debian 12 tinha 2 CVEs CRITICAL (`zlib1g` sem correção, `libbrotli1`); trocada pela Debian 13 depois do `trivy image`.
- **Dependência transitiva**: o AWS SDK trazia `apache5-client` → `httpcore5` com 2 CVEs HIGH; excluído em favor do `url-connection-client`.
- **Mascaramento de log**: o `requestId` (UUID) era mascarado como se fosse token; percebido no `docker compose` e corrigido com teste.
- **Spring Boot 4**: `RestClient.Builder` não é mais autoconfigurado sem starter próprio; o health trazia grupos de probes do Kubernetes. Corrigidos pelos testes de integração.
- **Política de deploy**: `s3:*` nos buckets de log do ALB apontado pelo `trivy config`; trocado por ações explícitas.
- **Workflows**: um `run:` com `:` quebrava o YAML e havia avisos do shellcheck; corrigidos pelo `actionlint`.
- **Porta 8080 ocupada** na máquina de desenvolvimento: compose passou a aceitar `SERVICE_PORT`.

## 4. Sugestões descartadas pela IA, com motivo

- **Actions oficiais do Trivy, gitleaks e checkov**: trocadas por imagens fixadas por digest para reduzir código de terceiros com acesso ao token do job (ADR 013).
- **Spring Boot 4.2** (mais recente): descartado porque o starter do Resilience4j 2.4.0 declara compatibilidade com a 4.0 (ADR 005).
- **Blue/green com CodeDeploy e tracing com ADOT**: avaliados e não feitos (ADRs 018 e 014).
- **Endpoints de interface no lugar do NAT**: mais caros neste tamanho e não eliminam o NAT (ADR 008).

## 5. Revisão humana (reservada ao autor)

> Seção deixada em aberto de propósito, para o autor registrar a revisão real. Sugestão de itens: o que leu linha a linha, o que mudou depois da geração, decisões em que discordou da IA, comandos que rodou na própria conta AWS e evidências capturadas em `docs/evidence/`.

| Data | Arquivo ou mudança | O que o revisor fez | Motivo |
|---|---|---|---|
