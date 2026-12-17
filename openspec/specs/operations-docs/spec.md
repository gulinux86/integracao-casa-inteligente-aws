# operations-docs Specification

## Purpose
TBD - created by archiving change m07-docs-runbook-custo-pdf. Update Purpose after archive.
## Requirements
### Requirement: Runbook dos seis cenários
`docs/runbook.md` DEVE (SHALL) cobrir token expirado (401), parceiro com 5xx/timeouts e circuito aberto, deploy revertido, crash loop/OOM, AccessDenied no segredo ou no KMS e 5xx do ALB sem erro do parceiro, cada um com sintoma, alarme, confirmação, consulta de Logs Insights, comandos da AWS CLI, mitigação e escalonamento.

#### Scenario: Alarme de token expirado
- **WHEN** o plantão abre o link da descrição do alarme
- **THEN** cai na seção 1 com os comandos para confirmar e trocar o token

### Requirement: Post-mortem simulado
`docs/postmortem-simulado.md` DEVE (SHALL) ser um post-mortem sem culpados, marcado como SIMULADO, com impacto, linha do tempo, causa raiz, o que funcionou, o que falhou e ações com responsáveis.

#### Scenario: Leitor desavisado
- **WHEN** alguém abre o arquivo
- **THEN** o aviso de exercício simulado aparece antes de qualquer dado

