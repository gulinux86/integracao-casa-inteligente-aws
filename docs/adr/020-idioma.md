# ADR 020: Documentação em português, código em inglês

- Status: aceito
- Data: 2026-12-17

## Contexto

Os avaliadores são brasileiros; a indústria escreve código, identificadores e nomes de recursos em inglês.

## Decisão

Documentação (README, arquitetura, ADRs, runbook, post-mortem, SLO, custo), especificações do OpenSpec e mensagens de commit em português do Brasil. Código, identificadores, nomes de recursos Terraform, nomes de arquivos de workflow e logs em inglês. Mensagens voltadas ao cliente final (corpos de problem details) em português.

## Alternativas consideradas

- **Tudo em inglês**: padrão de mercado, mas pior para a leitura de quem avalia. Rejeitada.
- **Tudo em português, inclusive código**: estranho para quem mantém e incompatível com bibliotecas e exemplos. Rejeitada.

## Consequências

- Campos de log em inglês (`event`, `upstreamStatus`) são contrato das métricas; descrições de alarmes ficam em português para o plantão.
