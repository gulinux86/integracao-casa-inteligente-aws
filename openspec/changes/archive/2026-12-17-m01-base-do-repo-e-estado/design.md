## Context

Repositório vazio. Não há credenciais AWS nesta sessão: tudo é validado com `terraform validate`, `tflint` e `checkov`. O usuário roda o `apply` do bootstrap uma vez, no terminal dele, e os ambientes passam a usar o bucket criado.

## Goals / Non-Goals

**Goals:** state remoto seguro com lock nativo; roles OIDC separadas para plan e deploy; ferramentas locais iguais às do CI.

**Non-Goals:** replicação do state entre regiões; organização AWS multi-conta; state do bootstrap em backend remoto.

## Decisions

1. **Bootstrap com state local** (ADR 004). O bucket não pode guardar o próprio state antes de existir. *Alternativas*: criar o bucket pelo console (manual, não auditável); migrar o state do bootstrap para o próprio bucket depois (possível, mas cria dependência circular na hora de destruir). Rejeitadas pela simplicidade.
2. **Lock nativo do S3 (`use_lockfile`)** em vez de DynamoDB. *Alternativa*: tabela DynamoDB, depreciada para isso desde o Terraform 1.11 e um recurso a mais. Rejeitada.
3. **SSE-KMS com a chave gerenciada `aws/s3`** e `bucket_key_enabled`; `use_customer_managed_kms` troca para uma CMK com rotação. *Alternativa*: CMK sempre (US$ 1/mês, estimativa, mais política de chave para manter). Rejeitada como padrão.
4. **Role de plan = política gerenciada `ReadOnlyAccess` + Deny explícito** de `secretsmanager:GetSecretValue`, `ssm:GetParameter*` e `s3:GetObject` fora do bucket de state, + escrita só em `*.tflock`. *Alternativa*: lista manual de ações de leitura (frágil: o provider AWS lê dezenas de atributos e o plan quebra a cada recurso novo). Rejeitada.
5. **Role de deploy com escopo por prefixo e tags.** ARNs com `${project}-*` onde a API suporta; para EC2 (VPC, subnets, SGs, NAT) usa `aws:RequestTag/project` na criação e `aws:ResourceTag/project` na alteração. Curingas só em ações sem suporte a recurso (`ecs:RegisterTaskDefinition`, `ecr:GetAuthorizationToken`, `ec2:Describe*`, Application Auto Scaling), cada um comentado. *Alternativa*: `AdministratorAccess` (comum em POCs, mas reprova no eixo de segurança). Rejeitada.
6. **Provedor OIDC opcional** (`create_github_oidc_provider`): a conta pode já ter um, e só pode existir um por URL. Com `false`, o bootstrap usa `data "aws_iam_openid_connect_provider"`.
7. **Trust policy**: `plan` aceita `sub = repo:<dono>/<repo>:pull_request`; `deploy` aceita `repo:<dono>/<repo>:ref:refs/heads/main` e `repo:<dono>/<repo>:environment:production`. `StringEquals`, nunca `StringLike` com curinga no dono.

### Recursos AWS pagos e a variável que os controla

| Recurso | Custo | Variável |
|---|---|---|
| Bucket S3 de state | centavos/mês (estimativa) | `noncurrent_version_retention_days` reduz versões guardadas |
| CMK KMS (opcional) | US$ 1/mês por chave (estimativa) | `use_customer_managed_kms` (padrão `false`) |

## Risks / Trade-offs

- [ReadOnlyAccess é amplo para leitura] → Deny explícito dos dados sensíveis; a role só é assumível por PR deste repositório.
- [Política de deploy pode faltar uma ação que o provider precisa] → falha aparece no primeiro apply com `AccessDenied` explícito; o runbook explica como ler o erro e a correção é um PR no bootstrap.
- [Bucket apagado por engano] → `prevent_destroy` e versionamento.
- [Pull requests de forks] → o GitHub não entrega token OIDC a workflows de forks com `pull_request`; o plan só roda para branches do próprio repositório.

## Migration Plan

1. `terraform -chdir=infra/bootstrap init && terraform -chdir=infra/bootstrap apply` (usuário, com credenciais de administrador uma única vez).
2. Copiar `state_bucket_name` para os `backend.tf` dos ambientes (Mudança 03) e os ARNs para as variáveis do repositório no GitHub (Mudança 04).
Rollback: ver proposal.

## Open Questions

- Se a conta já tem o provedor OIDC do GitHub, o usuário define `create_github_oidc_provider = false` (registrado em `docs/open-questions.md`).
