# ADR 001: Stack Java 21, Spring Boot e Maven

- Status: aceito
- Data: 2026-12-17

## Contexto

O serviço é pequeno (um proxy autenticado para a API do parceiro), mas o case avalia operação de produção. A stack do empregador é Java.

## Decisão

Java 21 (LTS), Spring Boot e Maven. A versão exata do Spring Boot é fixada pela compatibilidade com a biblioteca de resiliência (ADR da Mudança 02).

## Alternativas consideradas

- **Go ou Node.js**: imagem e inicialização menores, mas fogem da stack do empregador e tirariam o foco da conversa técnica. Rejeitadas.
- **Gradle**: equivalente; Maven é mais comum em times Java corporativos e tem cache simples no CI. Rejeitado sem perda.
- **Java 25**: LTS mais nova, mas o case pede Java 21 e o ecossistema de imagens base distroless está estável em 21. Rejeitado por ora.

## Consequências

- JVM pede mais memória que Go; a task usa `-XX:MaxRAMPercentage` e 1 GB no mínimo (ver custo).
- Inicialização de alguns segundos: o `health_check_grace_period_seconds` do ECS compensa.
