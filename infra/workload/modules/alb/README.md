# Módulo `alb`

ALB público em subnets públicas, target group `ip` com health check em `/health`, `drop_invalid_header_fields`, `desync_mitigation_mode = strictest` e `deregistration_delay` curto.

- Sem `certificate_arn`: um listener HTTP na porta 80 encaminhando para o target group. É a limitação aceita quando não há domínio (`docs/checkov-findings.md`).
- Com `certificate_arn`: listener HTTPS (TLS 1.3/1.2) e o HTTP só redireciona (301) para HTTPS.
- `enable_access_logs` (padrão `false`) cria um bucket S3 com SSE-S3, sem acesso público, só TLS e expiração em `access_logs_retention_days`. Custa armazenamento e requisições PUT; ligue durante investigação ou em prod.

Saídas: `alb_arn`, `alb_arn_suffix`, `alb_dns_name`, `base_url`, `security_group_id`, `target_group_arn`, `target_group_arn_suffix`.
