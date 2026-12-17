## 1. Documentos

- [x] 1.1 `docs/ARCHITECTURE.md` completo, `docs/arquitetura.mmd` e `docs/arquitetura.png`. Verificação: `docker run --rm -v $PWD/docs:/data minlag/mermaid-cli -i /data/arquitetura.mmd -o /data/arquitetura.png`
- [x] 1.2 `docs/runbook.md` e `docs/postmortem-simulado.md`. Verificação: `grep -c "^## [1-6]\." docs/runbook.md`
- [x] 1.3 `docs/custo-finops.md` com fontes e datas. Verificação: `grep -c "2026-12-17" docs/custo-finops.md`
- [x] 1.4 `docs/ai-usage-log.md`, `docs/interview-notes.md`, `README.md`, ADRs 019 e 020, `open-questions.md`. Verificação: `ls docs/adr/019-* docs/adr/020-*`
- [x] 1.5 Propósito das specs consolidadas. Verificação: `openspec validate --specs`

## 2. Verificação automática

- [x] 2.1 `scripts/check_docs.py`, `make docs-check` e job no CI. Verificação: `make docs-check && actionlint`
- [x] 2.2 `make docs-pdf`. Verificação: `make docs-pdf && ls dist/arquitetura-e-operacao.pdf`
