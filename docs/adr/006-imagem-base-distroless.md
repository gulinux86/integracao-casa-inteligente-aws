# ADR 006: Imagem base distroless Debian 13

- Status: aceito
- Data: 2026-12-17

## Contexto

A imagem precisa ser enxuta, rodar sem root, sem ferramentas de shell e sem vulnerabilidades CRITICAL no Trivy.

## Decisão

Build com `maven:3.9-eclipse-temurin-21`; runtime com `gcr.io/distroless/cc-debian13:nonroot` mais uma JRE 21 mínima montada com `jlink` num estágio próprio a partir de `eclipse-temurin:21-jdk-noble`, todos fixados por digest. A versão do Java de produção fica no nome dessa imagem: uma atualização da imagem do Maven (que o Dependabot pode propor com outro JDK) só afeta a compilação, que continua com `release 21`. Jar extraído em camadas (`-Djarmode=tools extract --layers`).

Histórico medido em 2026-12-17:

- Primeira versão, com `gcr.io/distroless/java21-debian13:nonroot`: 220 MB; `trivy image` com 0 CRITICAL e 9 CVEs HIGH em `libexpat1` (5) e `libuuid1` (4), todas sem correção publicada no Debian 13 (status `affected`). Os dois pacotes entram pela fontconfig da imagem Java, que um serviço headless não usa.
- Versão atual, com `cc-debian13` e JRE do `jlink`: `trivy image` com **0 HIGH e 0 CRITICAL** (14 pacotes do sistema, nenhum jar com achado). O CI sobe o contêiner e confere `/health` e `/dispositivos`, o que pega módulo faltando na JRE.

## Alternativas consideradas

- **Distroless Debian 12**: o Trivy apontou 2 CRITICAL (`zlib1g` com status `will_not_fix`, `libbrotli1`) e 8 HIGH. Rejeitada.
- **`eclipse-temurin:21-jre-alpine`**: menor, mas tem shell e gerenciador de pacotes, o que amplia a superfície de ataque. Rejeitada.
- **`gcr.io/distroless/java21-debian13`**: usada na primeira versão; trocada pelas 9 CVEs HIGH sem correção, em pacotes que o serviço não usa.
- **`cgr.dev/chainguard/jre`**: 0 CVEs, mas a tag gratuita é só `latest`, que acompanha a Java mais nova e não a 21. Rejeitada.

## Consequências

- Uma dependência nova que use um módulo do JDK fora da lista do `jlink` (Dockerfile) falha no teste de inicialização do CI com `NoClassDefFoundError`; a correção é acrescentar o módulo.
- O gate do `trivy image` falha em HIGH, além de CRITICAL. Uma CVE HIGH sem correção numa atualização da base vira uma decisão explícita (trocar a base ou aceitar no `.trivyignore.yaml` com justificativa), não um aviso ignorado.

- Sem shell, `docker exec` não serve para depurar; use logs, ECS Exec não está habilitado (ver runbook).
- O health check do contêiner fica a cargo do ALB (não há `curl` na imagem).
