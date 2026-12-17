## Why

O `trivy image` do pipeline apontava 9 CVEs HIGH na imagem do serviço, todas em `libexpat1` e `libuuid1` da `gcr.io/distroless/java21-debian13`, sem correção publicada no Debian 13. Os dois pacotes entram pela fontconfig e o serviço não os usa.

## What Changes

- Runtime passa a ser `gcr.io/distroless/cc-debian13:nonroot` com uma JRE 21 mínima montada por `jlink` num estágio próprio a partir de `eclipse-temurin:21-jdk-noble`, separado da imagem do Maven.
- O `ci.yml` sobe o contêiner (raiz somente leitura, sem capabilities) e confere `/health` e `/dispositivos`.
- O gate do `trivy image` falha em HIGH, além de CRITICAL.

## Capabilities

### New Capabilities
- Nenhuma.

### Modified Capabilities
- `service-container`: base sem os pacotes vulneráveis, teste de inicialização e gate em HIGH.

## Impact

- **Custo**: nenhum.
- **Rollback**: reverter o commit volta à `java21-debian13` e às 9 CVEs HIGH.
