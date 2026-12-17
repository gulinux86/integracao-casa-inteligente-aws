# ci-pipeline Specification

## Purpose
TBD - created by archiving change m04-pipelines-ci-cd. Update Purpose after archive.
## Requirements
### Requirement: Quality gates do serviço
O `ci.yml` DEVE (SHALL) rodar em pull requests `mvn verify` com cache, publicar o resumo do JaCoCo, fazer lint do Dockerfile, rodar gitleaks no diff do PR e `trivy fs` nas dependências, e falhar se qualquer um falhar.

#### Scenario: Teste quebrado
- **WHEN** um teste falha
- **THEN** o job `Build e testes (Maven)` falha e o PR fica bloqueado pelo check obrigatório

#### Scenario: Segredo no commit
- **WHEN** um commit do PR contém algo com formato de credencial
- **THEN** o gitleaks falha com o valor mascarado (`--redact`)

### Requirement: Scan da imagem
O `ci.yml` DEVE (SHALL) construir a imagem, enviar SARIF com HIGH e CRITICAL ao code scanning e falhar se houver vulnerabilidade CRITICAL.

#### Scenario: CVE crítica na base
- **WHEN** a imagem tem uma vulnerabilidade CRITICAL
- **THEN** o job `Imagem e scan (trivy image)` falha e o deploy não acontece

