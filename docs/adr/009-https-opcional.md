# ADR 009: HTTPS quando houver certificado

- Status: aceito
- Data: 2026-12-17

## Contexto

Um certificado ACM público exige um domínio validado. O autor pode não ter domínio para o case.

## Decisão

O módulo `alb` cria listener HTTPS (política `ELBSecurityPolicy-TLS13-1-2-2021-06`) e redirecionamento 301 de HTTP quando `certificate_arn` é informado. Sem ele, só o listener HTTP, com a limitação registrada e os achados do checkov suprimidos com justificativa (`docs/checkov-findings.md`).

## Alternativas consideradas

- **Certificado autoassinado importado no ACM**: navegadores e clientes rejeitam; só criaria um falso senso de segurança. Rejeitada.
- **CloudFront na frente com o certificado padrão `*.cloudfront.net`**: dá HTTPS sem domínio, mas adiciona um serviço, outra camada de cache e de custo. Registrada como alternativa se o avaliador exigir HTTPS sem domínio.

## Consequências

- Sem domínio, o tráfego cliente → ALB não é criptografado. O token do parceiro nunca passa por esse trecho (ele só existe entre a task e o parceiro, em HTTPS).
