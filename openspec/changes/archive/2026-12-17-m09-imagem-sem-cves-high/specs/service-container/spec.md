## MODIFIED Requirements

### Requirement: Imagem multi-stage não-root
A imagem DEVE (SHALL) ser construída em dois estágios (Maven para build; `eclipse-temurin:21-jdk` para montar uma JRE mínima com `jlink`; distroless `cc-debian13` para execução), rodar com usuário numérico não-root, sem shell, com `-XX:MaxRAMPercentage`, jar em camadas e label `org.opencontainers.image.revision` com o SHA do git.

#### Scenario: Usuário da imagem
- **WHEN** alguém inspeciona a imagem
- **THEN** `Config.User` é `65532:65532`

#### Scenario: Vulnerabilidades altas e críticas
- **WHEN** `trivy image --severity HIGH,CRITICAL --exit-code 1` roda na imagem
- **THEN** o comando termina com código 0

#### Scenario: Módulo do JDK faltando
- **WHEN** a JRE da imagem não tem um módulo que o serviço usa
- **THEN** o teste de inicialização do CI falha antes do scan
