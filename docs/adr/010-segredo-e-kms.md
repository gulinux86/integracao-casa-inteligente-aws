# ADR 010: Token no Secrets Manager, lido em runtime, KMS gerenciada por padrão

- Status: aceito
- Data: 2026-12-17

## Contexto

O token do parceiro é temporário, expira durante o case e não pode aparecer em código, imagem, repositório, pipeline, logs nem state.

## Decisão

- Terraform cria `aws_secretsmanager_secret` **sem** `aws_secretsmanager_secret_version`; o valor é gravado com `put-secret-value` lendo de `/dev/stdin` (`docs/token-rotation.md`).
- A aplicação lê o segredo com o AWS SDK, usando a task role, guarda em cache por 300 s e relê uma vez ao receber 401.
- Criptografia com a chave gerenciada `aws/secretsmanager`; `use_customer_managed_kms = true` troca para CMK com rotação, e a task role ganha `kms:Decrypt` com `kms:ViaService`.

## Alternativas consideradas

- **`secrets` da task definition (injeção como variável de ambiente pelo ECS)**: simples, mas o valor só muda com nova task (exige deploy para trocar o token) e fica visível no ambiente do processo. Rejeitada.
- **`aws_secretsmanager_secret_version` com variável sensível**: o valor vai para o state em texto. Rejeitada.
- **SSM Parameter Store SecureString**: mais barato, mas o case pede Secrets Manager e perde-se o versionamento com rótulos. Rejeitada.
- **CMK sempre**: custo mensal por chave e política de chave para manter, sem ganho exigido pelo case. Rejeitada como padrão.

## Consequências

- Troca do token sem deploy, em até 5 minutos (ou na hora, via releitura após 401).
- Leituras do Secrets Manager são cobradas por chamada; o cache limita o volume.
