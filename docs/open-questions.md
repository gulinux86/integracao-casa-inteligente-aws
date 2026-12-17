# Questões em aberto

Itens que não puderam ser confirmados nesta sessão, com o padrão seguro adotado. Confira e ajuste antes do primeiro `apply`.

| # | Questão | Padrão adotado | Como confirmar |
|---|---|---|---|
| 1 | A conta AWS já tem o provedor OIDC `token.actions.githubusercontent.com`? Só pode existir um por conta. | `create_github_oidc_provider = true` em `infra/bootstrap/terraform.tfvars` | `aws iam list-open-id-connect-providers`; se aparecer, mude para `false` |
| 2 | O nome da change no OpenSpec não pode começar com dígito (`openspec new change` recusa). | Prefixo `m`: `m01-base-do-repo-e-estado` em vez de `01-base-do-repo-e-estado` | Não exige ação |
