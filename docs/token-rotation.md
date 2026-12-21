# Troca do token do parceiro

O token de acesso à API do parceiro é temporário e **expira em no máximo 2 horas**, segundo a documentação do parceiro. A troca é manual, por decisão, seguindo este procedimento (`docs/open-questions.md`, item 11). Ele fica só no AWS Secrets Manager (segredo `casa-inteligente-<env>-partner-token`), nunca em código, imagem, repositório, variáveis do pipeline, logs ou state do Terraform. O Terraform cria o segredo **sem valor**; o valor é gravado por este procedimento.

## Quando trocar

- O alarme `casa-inteligente-<env>-upstream-unauthorized` disparou (o parceiro respondeu 401/403 mesmo depois da releitura do segredo). Ver `docs/runbook.md#1-token-do-parceiro-expirado-401`.
- Antes da expiração conhecida do token atual.
- Primeiro deploy (o segredo nasce vazio e `/dispositivos` responde 503 `credential-unavailable` até o valor existir).

## Passo a passo (terminal do operador, com credenciais AWS de quem pode gravar o segredo)

1. **Gerar o token** na plataforma de gerenciamento de APIs do parceiro: página **Contas**, opção **Token Temporário**. Copie o valor. Não cole em chat, ticket nem arquivo.

2. **Descobrir o segredo** (o ARN não é sensível). O segredo é da camada `workload` do Terraform, que tem o próprio state (ADR 023):

   ```bash
   ENV=dev
   BUCKET=$(terraform -chdir=infra/bootstrap output -raw state_bucket_name)
   terraform -chdir=infra/workload init -reconfigure \
     -backend-config=environments/$ENV/backend.hcl -backend-config="bucket=$BUCKET" >/dev/null
   SECRET_ID=$(terraform -chdir=infra/workload output -raw partner_token_secret_arn)
   ```

3. **Gravar o valor lendo da entrada padrão**, para ele não ficar no histórico do shell nem na lista de processos:

   ```bash
   aws secretsmanager put-secret-value --secret-id "$SECRET_ID" --secret-string file:///dev/stdin
   # cole o token, Enter, depois Ctrl+D
   ```

   O valor é o token em texto puro (sem JSON, sem o prefixo `Bearer`). Espaços e quebras de linha nas pontas são removidos pela aplicação.

4. **Conferir que a versão nova existe**, sem ler o valor:

   ```bash
   aws secretsmanager describe-secret --secret-id "$SECRET_ID" \
     --query '{alterado: LastChangedDate, versoes: VersionIdsToStages}'
   ```

5. **Validar com uma requisição**:

   ```bash
   URL=$(terraform -chdir=infra/workload output -raw service_url)
   curl -s -o /dev/null -w '%{http_code}\n' "$URL/dispositivos"   # esperado: 200
   ```

   E nos logs (CloudWatch Logs Insights, log group `/casa-inteligente/dev/service`):

   ```
   fields @timestamp, event, upstreamStatus
   | filter event in ["secret_loaded", "upstream_token_refresh", "upstream_unauthorized"]
   | sort @timestamp desc | limit 20
   ```

## Por que não precisa de novo deploy

A aplicação lê o segredo em tempo de execução e guarda o valor em cache por `TOKEN_CACHE_TTL` (300 s). Em no máximo 5 minutos todas as tasks usam o token novo.

**Se for urgente**: não precisa esperar o TTL. Com o token antigo expirado, a primeira chamada recebe 401, a aplicação **invalida o cache, relê o segredo e repete a chamada uma vez**, já com o token novo. Se mesmo assim quiser renovar todas as tasks na hora:

```bash
aws ecs update-service --cluster casa-inteligente-dev-cluster --service casa-inteligente-dev-service --force-new-deployment
```

## Voltar para o token anterior

O Secrets Manager mantém a versão anterior com o rótulo `AWSPREVIOUS`:

```bash
aws secretsmanager list-secret-version-ids --secret-id "$SECRET_ID" \
  --query 'Versions[].{id: VersionId, rotulos: VersionStages}'
aws secretsmanager update-secret-version-stage --secret-id "$SECRET_ID" \
  --version-stage AWSCURRENT --move-to-version-id <id-AWSPREVIOUS> --remove-from-version-id <id-AWSCURRENT>
```

## O que nunca fazer

- Colocar o token em `terraform.tfvars`, `.env`, variáveis ou secrets do GitHub, `docker-compose.yml`, testes ou documentação.
- Criar `aws_secretsmanager_secret_version` no Terraform (o valor iria para o state).
- Usar `--secret-string "<token>"` na linha de comando (fica no histórico e no `ps`).
- Ligar log `DEBUG` em clientes HTTP (registram cabeçalhos).

## API key dos clientes (`X-API-Key`)

O mesmo padrão vale para a chave que os clientes enviam em `/dispositivos` (segredo `casa-inteligente-<env>-api-key`, ADR 016). Diferente do token do parceiro, ela é gerada por nós:

```bash
API_KEY_SECRET=$(terraform -chdir=infra/workload output -raw api_key_secret_arn)
openssl rand -base64 32 | tr -d '\n' | aws secretsmanager put-secret-value --secret-id "$API_KEY_SECRET" --secret-string file:///dev/stdin
```

Para entregar a chave a um cliente, leia-a uma vez por um canal seguro (cofre de senhas do time), nunca por chat ou e-mail. Para trocar sem derrubar clientes: combine a janela, grave a chave nova, avise os clientes, e lembre que as tasks aceitam a chave antiga por até 5 minutos (cache). Validação:

```bash
curl -s -o /dev/null -w '%{http_code}\n' "$URL/dispositivos"                          # esperado: 401
curl -s -o /dev/null -w '%{http_code}\n' -H "X-API-Key: $(cat /caminho/seguro)" "$URL/dispositivos"   # esperado: 200
```
