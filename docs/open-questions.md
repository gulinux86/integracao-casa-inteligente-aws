# Questões em aberto

Itens que não puderam ser confirmados nesta sessão, com o padrão seguro adotado. Confira e ajuste antes do primeiro `apply`.

| # | Questão | Padrão adotado | Como confirmar |
|---|---|---|---|
| 1 | A conta AWS já tem o provedor OIDC `token.actions.githubusercontent.com`? Só pode existir um por conta. | `create_github_oidc_provider = true` em `infra/bootstrap/terraform.tfvars` | `aws iam list-open-id-connect-providers`; se aparecer, mude para `false` |
| 2 | O nome da change no OpenSpec não pode começar com dígito (`openspec new change` recusa). | Prefixo `m`: `m01-base-do-repo-e-estado` em vez de `01-base-do-repo-e-estado` | Não exige ação |
| 3 | Nome do cabeçalho de autenticação da API do parceiro. | `UPSTREAM_AUTH_HEADER=Authorization` | Portal do parceiro (documentação da API) |
| 4 | Esquema do cabeçalho (`Bearer`, outro prefixo ou só o token). | `UPSTREAM_AUTH_SCHEME=Bearer` | Portal do parceiro; vazio envia só o token |
| 5 | Método HTTP do endpoint `listar-dispositivos/v1`. | `UPSTREAM_METHOD=GET` (retry habilitado por ser idempotente) | Portal do parceiro; se for `POST`, o retry é desligado automaticamente |
| 6 | Formato da resposta do parceiro. | Não modelado: o JSON é devolvido sem alteração | Smoke test manual único com o token real |
| 7 | Formato do valor do segredo. | Texto puro com o token (sem JSON) | Ver `docs/token-rotation.md` |
| 8 | A porta 8080 do host pode estar ocupada na máquina de desenvolvimento. | `SERVICE_PORT` e `WIREMOCK_PORT` no compose (padrões 8080 e 8081) | `SERVICE_PORT=18080 make local-up` |
| 9 | SLA de disponibilidade do parceiro. | SLO proposto de 99,5% (`docs/slo.md`), a revisar | Contrato ou suporte do parceiro |
| 10 | Domínio e certificado ACM para HTTPS. | Só HTTP no ALB (ADR 009) | Definir `certificate_arn` quando houver domínio |
| 11 | Validade do token temporário do parceiro (quanto tempo dura). | Troca manual quando o alarme de token expirado dispara | Portal do parceiro; com a validade conhecida, agendar lembrete (ação do post-mortem simulado) |
| 12 | Imagem para ARM64 (Graviton). | `cpu_architecture = "X86_64"` | Adicionar `platforms: linux/amd64,linux/arm64` no build do `terraform-deploy.yml` antes de trocar para `ARM64` |
