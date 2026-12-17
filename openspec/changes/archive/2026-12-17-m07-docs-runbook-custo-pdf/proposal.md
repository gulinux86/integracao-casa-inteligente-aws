## Why

A nota de comunicação (15%) e a preparação para a entrevista dependem de documentação clara: como o sistema funciona, por que foi feito assim, quanto custa, como operar e como subir e destruir.

Requisitos do case cobertos: **RT11** (custo e FinOps), **RT12** (runbook e post-mortem simulado), ADRs de todas as decisões e a nota de documentação.

## What Changes

- `docs/ARCHITECTURE.md` completo: contexto, diagrama (Mermaid + PNG versionado), fluxo de requisição, rede, segurança, CI/CD, observabilidade, resiliência, trade-offs, como subir, como destruir, construído x não construído.
- `docs/runbook.md` (6 cenários), `docs/postmortem-simulado.md`, `docs/custo-finops.md` (preços de lista com fonte e data), `docs/ai-usage-log.md`, `docs/interview-notes.md`, README final.
- ADRs 019 (ambientes) e 020 (idioma); propósito preenchido nas specs consolidadas do OpenSpec.
- `make docs-pdf` (pandoc em Docker) e `make docs-check` + job no CI (`scripts/check_docs.py`).

## Capabilities

### New Capabilities
- `architecture-docs`: documento de arquitetura e operação, ADRs e PDF.
- `operations-docs`: runbook, post-mortem simulado e notas de incidente.
- `cost-finops`: estimativa de custo com fontes e recomendações.

### Modified Capabilities
- Nenhuma.

## Impact

- **Custo**: nenhum recurso AWS. O documento de custo estima os recursos das Mudanças 03 a 06.
- **Rollback**: reverter o commit; nada em runtime depende destes arquivos.
