# Questões em aberto

Itens que não puderam ser confirmados nesta sessão, com o padrão seguro adotado. Confira e ajuste antes do primeiro `apply`.

| # | Questão | Padrão adotado | Como confirmar |
|---|---|---|---|
| 1 | A conta AWS já tem o provedor OIDC `token.actions.githubusercontent.com`? Só pode existir um por conta. | `create_github_oidc_provider = true` em `infra/bootstrap/terraform.tfvars` | `aws iam list-open-id-connect-providers`; se aparecer, mude para `false` |
| 2 | O nome da change no OpenSpec não pode começar com dígito (`openspec new change` recusa). | Prefixo `m`: `m01-base-do-repo-e-estado` em vez de `01-base-do-repo-e-estado` | Não exige ação |
| 3 | Nome do cabeçalho de autenticação da API do parceiro. | **Confirmado** na documentação do parceiro (2026-12-18): `Authorization` | Não exige ação |
| 4 | Esquema do cabeçalho (`Bearer`, outro prefixo ou só o token). | **Confirmado** (2026-12-18): `Authorization: Bearer <token>` | Não exige ação |
| 5 | Método HTTP do endpoint `listar-dispositivos/v1`. | **Confirmado** (2026-12-18): `POST` com corpo JSON `{"tamanhoPagina":20,"pagina":1,"origem":"todos"}` (`UPSTREAM_BODY`). Retry mantido por `UPSTREAM_RETRYABLE=true`, porque a listagem só consulta dados | Com `GET` sem corpo, o parceiro respondia 500 |
| 6 | Formato da resposta do parceiro. | **Confirmado** no smoke test manual (2026-12-18): HTTP 200 com envelope `{"status": "sucesso", "data": [...]}`, um objeto por dispositivo. Continua não modelado: o JSON é devolvido sem alteração | Não exige ação; se o parceiro devolver HTTP 200 com `status` diferente de `sucesso`, o serviço repassa o corpo como está |
| 7 | Formato do valor do segredo. | Texto puro com o token (sem JSON) | Ver `docs/token-rotation.md` |
| 8 | A porta 8080 do host pode estar ocupada na máquina de desenvolvimento. | `SERVICE_PORT` e `WIREMOCK_PORT` no compose (padrões 8080 e 8081) | `SERVICE_PORT=18080 make local-up` |
| 9 | SLA de disponibilidade do parceiro. | SLO proposto de 99,5% (`docs/slo.md`), a revisar | Contrato ou suporte do parceiro |
| 10 | Domínio e certificado ACM para HTTPS. | Só HTTP no ALB (ADR 009) | Definir `certificate_arn` quando houver domínio |
| 11 | Validade do token temporário do parceiro (quanto tempo dura). | **Confirmado** (2026-12-18): no máximo 2 horas. A documentação cita o endpoint `/autenticacao/renovarToken` para obter um token de duração estendida, cujo contrato (método, corpo, resposta) ainda não foi verificado. Até lá, a troca é manual (`docs/token-rotation.md`) | Documentação do `renovarToken` no portal; automatizar a renovação numa mudança futura |
| 12 | Imagem para ARM64 (Graviton). | `cpu_architecture = "X86_64"` | Adicionar `platforms: linux/amd64,linux/arm64` no build do `terraform-deploy.yml` antes de trocar para `ARM64` |
