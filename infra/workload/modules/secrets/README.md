# Módulo `secrets`

Cria o segredo `<name_prefix>-partner-token` **sem valor**: não há `aws_secretsmanager_secret_version`, então o token nunca aparece no state nem na saída do `plan`. O valor é cadastrado com `aws secretsmanager put-secret-value` lendo da entrada padrão (`docs/token-rotation.md`).

| Entrada | Padrão | Uso |
|---|---|---|
| `use_customer_managed_kms` | `false` | `true` cria CMK com rotação (custo mensal por chave) |
| `recovery_window_in_days` | `30` | `0` apaga na hora (útil no dev para recriar com o mesmo nome) |

Saídas: `secret_arn` e `kms_key_arn` (null sem CMK). Só ARNs, nenhum valor.
