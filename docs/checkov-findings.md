# Achados aceitos do checkov, do trivy config e do trivy image

Resultado em 2026-12-17: `checkov -d infra --framework terraform` → **307 aprovados, 0 reprovados, 55 suprimidos** (contagem por instância de módulo: dev e prod contam separado). `trivy config --severity CRITICAL,HIGH` → **0 achados** depois das exceções de `.trivyignore.yaml`.

Cada supressão está no próprio recurso (`# checkov:skip=<ID>: <motivo>`). Tabela consolidada:

| ID | Recurso | Por que foi aceito | O que mudaria a decisão |
|---|---|---|---|
| CKV_AWS_2, CKV_AWS_103, CKV2_AWS_20 / trivy AWS-0054 | Listener HTTP do ALB | Sem domínio não há certificado ACM; o listener HTTP é o único possível. Com `certificate_arn`, o módulo cria HTTPS (TLS 1.3/1.2) e o HTTP só redireciona. | Ter um domínio: definir `certificate_arn` |
| CKV_AWS_378 | Target group HTTP | TLS termina no ALB; o trecho ALB → task fica em subnets privadas, liberado só pelo security group do ALB. | Exigência de criptografia ponta a ponta (TLS na aplicação) |
| CKV_AWS_260 / trivy AWS-0053 | Entrada 80 e ALB público | É a porta de entrada do serviço. | Expor via CloudFront ou API Gateway privado |
| CKV2_AWS_28 | WAF no ALB | Controlado por `enable_waf`: `true` no prod, `false` no dev por custo (ADR 017). | — |
| CKV_AWS_91 | Access logs do ALB | Variável `enable_alb_access_logs` (ligado no prod, desligado no dev por custo). | — |
| CKV_AWS_150 | Deletion protection do ALB | Variável (true no prod, false no dev para permitir destroy). | — |
| CKV_AWS_382 / trivy AWS-0104 | Saída das tasks para `0.0.0.0/0` | Só a porta 443; destinos com IP dinâmico (parceiro, ECR, Secrets Manager, CloudWatch). | Endpoints de interface + proxy de saída com lista de domínios |
| CKV_AWS_65 | Container Insights | Variável `container_insights` (padrão true); o checkov não resolve variável. | — |
| CKV_AWS_394 | Data source de AZs | `slice(0, az_count)` fixa a quantidade de AZs. | — |
| CKV_AWS_158 | KMS nos log groups (aplicação, flow logs, WAF) | Logs do CloudWatch já são criptografados com chave da AWS; CMK custa por chave por mês. | Exigência regulatória de chave própria |
| CKV_AWS_338 | Retenção de logs menor que 1 ano | 14 dias (dev) e 30 dias (prod) por custo de armazenamento. | Requisito de auditoria/compliance |
| CKV_AWS_356 | `Resource: "*"` em `ecr:GetAuthorizationToken` e `logs:DescribeLogGroups` | A AWS não suporta permissão por recurso nessas ações. | — |
| CKV2_AWS_57 | Rotação automática dos segredos (token e API key) | O token é emitido manualmente no portal do parceiro; não existe API para uma Lambda de rotação chamar. Processo manual em `docs/token-rotation.md`. A API key exige coordenar com os clientes. | Parceiro oferecer OAuth client credentials; clientes migrarem para JWT (ADR 016) |
| CKV_AWS_149 | CMK no segredo | `use_customer_managed_kms` (padrão false); a chave gerenciada é aceita pelo case. | — |
| CKV_AWS_144, CKV_AWS_18, CKV2_AWS_62 | Bucket de state | Replicação, access logs e notificações não se pagam aqui; versionamento + `prevent_destroy` + CloudTrail cobrem recuperação e auditoria. | Ambiente regulado |
| CKV_AWS_144, CKV_AWS_145, CKV_AWS_18, CKV2_AWS_62, CKV_AWS_21 | Bucket de access logs do ALB | Access logs do ALB só aceitam SSE-S3; logs expiram por lifecycle; replicar ou versionar só aumentaria custo. | — |
| CKV_AWS_26 / trivy AWS-0095 | Tópico SNS dos alarmes sem criptografia | O CloudWatch não consegue publicar em tópico cifrado com a chave gerenciada `aws/sns` (a política dessa chave não autoriza o serviço). As mensagens só têm nome e estado do alarme. | Mensagens com dado sensível: CMK com política para `cloudwatch.amazonaws.com` |

## CVEs aceitas na imagem (`trivy image`)

O gate da imagem reprova em HIGH ou CRITICAL. Uma CVE só é aceita com justificativa e **data de expiração** em `.trivyignore.yaml`: ao expirar, o pipeline volta a reprovar e a decisão é revista. As aceitas continuam visíveis no relatório do CI (`--show-suppressed`).

| CVE | Pacote | Por que foi aceita | Expira | O que mudaria a decisão |
|---|---|---|---|---|
| CVE-2026-146838 (HIGH) | `libc6` 2.41-12+deb13u6, da base `distroless/cc-debian13` | Apareceu em 2026-12-23 e barrou o deploy. Sem correção no Debian 13 (o tracker marca `<no-dsa>`, *Minor issue*), e a imagem base mais nova tem o mesmo pacote. O estouro só ocorre ao converter texto no charset CP1255, usado apenas pelo locale `yi_US`; a imagem não tem locales e a JVM converte charsets sem as funções afetadas. | 2027-01-22 | Correção publicada no Debian 13 (atualizar o digest da base) ou indício de exploração sem o locale |
