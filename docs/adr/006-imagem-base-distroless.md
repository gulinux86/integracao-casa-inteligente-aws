# ADR 006: Imagem base distroless Debian 13

- Status: aceito
- Data: 2026-12-17

## Contexto

A imagem precisa ser enxuta, rodar sem root, sem ferramentas de shell e sem vulnerabilidades CRITICAL no Trivy.

## Decisão

Build com `maven:3.9-eclipse-temurin-21` e runtime com `gcr.io/distroless/java21-debian13:nonroot`, ambos fixados por digest. Jar extraído em camadas (`-Djarmode=tools extract --layers`).

Resultado medido em 2026-12-17: imagem de **220 MB**; `trivy image` com 0 CRITICAL e 9 CVEs HIGH em 2 pacotes do sistema (`libexpat1`, `libuuid1`), todas sem correção publicada (status `affected`).

## Alternativas consideradas

- **Distroless Debian 12**: o Trivy apontou 2 CRITICAL (`zlib1g` com status `will_not_fix`, `libbrotli1`) e 8 HIGH. Rejeitada.
- **`eclipse-temurin:21-jre-alpine`**: menor, mas tem shell e gerenciador de pacotes, o que amplia a superfície de ataque. Rejeitada.
- **JRE customizada com `jlink`**: imagem menor, mas cada dependência nova pode exigir um módulo a mais; manutenção maior para o ganho. Rejeitada por ora.

## Consequências

- Sem shell, `docker exec` não serve para depurar; use logs, ECS Exec não está habilitado (ver runbook).
- O health check do contêiner fica a cargo do ALB (não há `curl` na imagem).
