# Módulo `ecr`

Repositório `<name_prefix>-service` com tags imutáveis, scan no push, criptografia KMS (chave gerenciada `aws/ecr`) e lifecycle: imagens sem tag expiram em 7 dias e só as `keep_last_images` mais recentes ficam.

Entradas: `name_prefix`, `keep_last_images` (20), `force_delete` (false). Saídas: `repository_url`, `repository_arn`, `repository_name`.
