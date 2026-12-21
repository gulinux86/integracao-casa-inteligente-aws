# ADR 004: Layout do state do Terraform

- Status: aceito; layout atualizado pelo [ADR 023](023-camadas-foundation-e-workload.md)
- Data: 2026-12-17

## Contexto

Os ambientes precisam de state remoto, criptografado, com lock, e o pipeline precisa ler e gravar esse state com credenciais temporárias.

## Decisão

- Camada `infra/bootstrap` com **state local**, aplicada uma vez pelo usuário, que cria o bucket de state e as roles OIDC.
- Ambientes `infra/envs/dev` e `infra/envs/prod` com **backend S3** no bucket do bootstrap, chave `<env>/terraform.tfstate`, `encrypt = true` e **`use_lockfile = true`** (lock nativo do S3, Terraform >= 1.10).
- Bucket versionado, SSE-KMS (`aws/s3` por padrão, CMK com `use_customer_managed_kms`), bloqueio de acesso público, política só TLS, lifecycle de versões antigas e `prevent_destroy`.

## Alternativas consideradas

- **Tabela DynamoDB para lock**: o padrão antigo, depreciado desde o Terraform 1.11; um recurso a mais sem ganho. Rejeitada.
- **Terraform Cloud/HCP**: resolve state e lock, mas adiciona uma conta externa e outro modelo de credenciais. Rejeitada.
- **Workspaces em vez de pastas por ambiente**: menos código, mas o mesmo backend e as mesmas variáveis por padrão facilitam aplicar no ambiente errado. Rejeitada.
- **Migrar o state do bootstrap para o próprio bucket**: dependência circular para destruir. Rejeitada; o `terraform.tfstate` do bootstrap fica só na máquina do usuário (ignorado pelo git) e é recriável por `terraform import`.

## Consequências

- O state do bootstrap é local: perdê-lo não apaga recursos, mas exige `import` para voltar a gerenciá-los.
- Destruir o projeto exige esvaziar o bucket (inclusive versões) e remover o `prevent_destroy` de propósito.
