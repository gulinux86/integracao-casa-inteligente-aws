# architecture-docs Specification

## Purpose
TBD - created by archiving change m07-docs-runbook-custo-pdf. Update Purpose after archive.
## Requirements
### Requirement: Documento de arquitetura e operação
`docs/ARCHITECTURE.md` DEVE (SHALL) conter contexto, diagrama com fonte Mermaid e imagem renderizada versionada, fluxo de requisição, rede, modelo de segurança, CI/CD, observabilidade, resiliência, tabela de trade-offs, os comandos exatos para subir e destruir na ordem certa e a lista do que foi e do que não foi construído.

#### Scenario: Destruir sem sobras
- **WHEN** o usuário segue "Como destruir"
- **THEN** o ambiente, os segredos (com a janela de recuperação explicada), o bucket de state (com versões) e o bootstrap são removidos, e um comando final confere que nada com a tag do projeto sobrou

### Requirement: ADRs para todas as decisões
Cada decisão tomada e cada opcional não feito DEVE (SHALL) ter um ADR com contexto, decisão, alternativas e consequências.

#### Scenario: Opcional pulado
- **WHEN** um item de Nível 3 não foi feito
- **THEN** existe um ADR explicando o motivo e o próximo passo

### Requirement: Documentação verificável
`make docs-check` DEVE (SHALL) falhar se houver link ou âncora quebrada entre os `.md`, âncora do runbook inexistente citada por alarme ou marcador de pendência; `make docs-pdf` DEVE gerar um PDF único.

#### Scenario: Seção do runbook renomeada
- **WHEN** alguém renomeia um título do runbook usado por um alarme
- **THEN** o job de documentação do CI falha

