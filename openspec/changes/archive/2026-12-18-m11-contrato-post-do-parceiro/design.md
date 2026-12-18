## Context

O contrato do parceiro era desconhecido no início do case, por isso método, cabeçalho e esquema ficaram configuráveis com padrões seguros (`GET`, `Authorization`, `Bearer`). A documentação do parceiro agora confirma `POST` com corpo JSON.

## Goals / Non-Goals

**Goals:** chamar o parceiro conforme a documentação sem modelar o corpo da resposta; manter retry, circuit breaker e mascaramento de token.

**Non-Goals:** paginação exposta ao cliente de `/dispositivos`; renovação automática do token.

## Decisions

- **Corpo como texto configurável, não modelado.** `UPSTREAM_BODY` é enviado como está. Alternativa considerada: expor `pagina` e `tamanhoPagina` como query string de `/dispositivos`. Rejeitada por agora: os limites aceitos pelo parceiro não estão documentados, e o case pede a lista da conta, não uma API paginada.
- **Retry explícito para POST de consulta.** RFC 9110 trata `POST` como não idempotente, e a regra do case permite retry só em chamadas idempotentes. A listagem não altera estado no parceiro, então é idempotente no efeito; `UPSTREAM_RETRYABLE=true` declara isso de forma explícita e auditável, em vez de tratar todo `POST` como repetível.
- **Padrão no código e no Terraform.** O padrão `POST` fica no `application.yml` e em `upstream_method`; o corpo fica só no `application.yml`, para não duplicar JSON em HCL.

## Risks / Trade-offs

- [Mais de 20 dispositivos na conta] → só a primeira página volta; ajuste por `UPSTREAM_BODY` sem novo build.
- [Contrato do parceiro mudar] → método e corpo continuam configuráveis.
- [Token de 2 horas] → troca manual frequente; registrado como pendência (renovação automática).
