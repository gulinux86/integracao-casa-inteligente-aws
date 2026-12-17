# service-container Specification

## Purpose
Imagem de contêiner multi-stage, não-root, com raiz somente leitura, e ambiente local com WireMock.
## Requirements
### Requirement: Imagem multi-stage não-root
A imagem DEVE (SHALL) ser construída em dois estágios (Maven para build, JRE distroless para execução), rodar com usuário numérico não-root, sem shell, com `-XX:MaxRAMPercentage`, jar em camadas e label `org.opencontainers.image.revision` com o SHA do git.

#### Scenario: Usuário da imagem
- **WHEN** alguém inspeciona a imagem
- **THEN** `Config.User` é `65532:65532`

#### Scenario: Vulnerabilidades críticas
- **WHEN** `trivy image --severity CRITICAL --exit-code 1` roda na imagem
- **THEN** o comando termina com código 0

### Requirement: Raiz somente leitura
O contêiner DEVE (SHALL) funcionar com o sistema de arquivos raiz somente leitura, com apenas `/tmp` gravável.

#### Scenario: Compose com read_only
- **WHEN** o serviço sobe no compose com `read_only: true`, `tmpfs: /tmp` e `cap_drop: ALL`
- **THEN** `/health` responde 200

### Requirement: Ambiente local com WireMock
O `docker-compose.yml` DEVE (SHALL) subir o serviço contra o WireMock com os stubs de `mock/wiremock/` (ok, vazio, 401, 500, lento), sem credencial real.

#### Scenario: Cenário de erro local
- **WHEN** o serviço sobe com `UPSTREAM_PATH=/cenarios/500/produtos/listar-dispositivos/v1`
- **THEN** `/dispositivos` responde 503 com `Retry-After`

