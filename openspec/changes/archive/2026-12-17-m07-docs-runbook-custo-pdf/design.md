## Context

As Mudanças 01 a 06 deixaram ADRs, `token-rotation.md`, `slo.md`, `checkov-findings.md` e partes do `ARCHITECTURE.md`. Esta mudança fecha a documentação e a torna verificável.

## Goals / Non-Goals

**Goals:** um documento que se lê de cima para baixo em 20 minutos; números conferíveis; nada de link quebrado ou pendência escondida.

**Non-Goals:** site de documentação (MkDocs/Docusaurus); tradução para inglês.

## Decisions

1. **Preços pela Price List API pública e pelos mapas de preço das páginas da AWS**, com a data da consulta; volumes como premissas explícitas. *Alternativa*: valores de memória (proibido pelas regras) ou só a calculadora (não deixa rastro). Rejeitadas.
2. **Diagrama em Mermaid com PNG versionado**: o Mermaid renderiza no GitHub e é revisável em diff; o PNG serve ao PDF. Renderizado com `minlag/mermaid-cli` em Docker.
3. **PDF por pandoc em Docker** (`pandoc/extra`, XeLaTeX, Latin Modern): nenhuma ferramenta local além do Docker.
4. **Verificador próprio de links** (`scripts/check_docs.py`, sem dependências): também confere as âncoras do runbook usadas nas descrições dos alarmes do Terraform, algo que linters de Markdown comuns não fazem.
5. **`ai-usage-log.md` honesto**: só registra o que a IA fez e corrigiu; a revisão humana fica numa seção reservada ao autor.

### Recursos AWS pagos e a variável que os controla

Nenhum.

## Risks / Trade-offs

- [Preços mudam] → data e fonte em cada valor; Infracost no PR para mudanças.
- [Documentação diverge do código] → `docs-check` no CI; ADRs referenciam arquivos.

## Migration Plan

Nada a migrar.

## Open Questions

- Itens 9 a 12 de `docs/open-questions.md`.
