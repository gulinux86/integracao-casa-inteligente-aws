# Custo mensal estimado e FinOps

> **Todos os valores são estimativas** em dólares (USD), sem impostos, com preços de lista sob demanda consultados em **2026-12-17** na AWS Price List API pública (arquivos com `publicationDate` 2026-12-10) e nos mapas de preço que alimentam as páginas públicas de preço da AWS. Volumes de tráfego e de logs são premissas, não medições. Confira na [calculadora da AWS](https://calculator.aws/) antes de decidir.

## Fontes dos preços

| Serviço | Fonte (consultada em 2026-12-17) |
|---|---|
| Fargate | `https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonECS/current/sa-east-1/index.json` (e `us-east-1`); página: https://aws.amazon.com/fargate/pricing/ |
| ALB | `.../offers/v1.0/aws/AWSELB/current/<região>/index.json`; página: https://aws.amazon.com/elasticloadbalancing/pricing/ |
| NAT gateway | `https://b0.p.awsstatic.com/pricing/2.0/meteredUnitMaps/ec2/USD/current/natgateway.json`; página: https://aws.amazon.com/vpc/pricing/ |
| IPv4 público, VPC endpoints | `https://b0.p.awsstatic.com/pricing/2.0/meteredUnitMaps/vpc/USD/current/vpc.json`; página: https://aws.amazon.com/vpc/pricing/ |
| CloudWatch (logs, métricas, alarmes) | `.../offers/v1.0/aws/AmazonCloudWatch/current/<região>/index.json`; página: https://aws.amazon.com/cloudwatch/pricing/ |
| Secrets Manager | `.../offers/v1.0/aws/AWSSecretsManager/current/<região>/index.json`; página: https://aws.amazon.com/secrets-manager/pricing/ |
| KMS | `.../offers/v1.0/aws/awskms/current/<região>/index.json`; página: https://aws.amazon.com/kms/pricing/ |
| ECR | `.../offers/v1.0/aws/AmazonECR/current/<região>/index.json`; página: https://aws.amazon.com/ecr/pricing/ |
| WAF | `.../offers/v1.0/aws/awswaf/current/<região>/index.json`; página: https://aws.amazon.com/waf/pricing/ |
| Transferência de dados | `https://b0.p.awsstatic.com/pricing/2.0/meteredUnitMaps/datatransfer/USD/current/datatransfer.json`; página: https://aws.amazon.com/ec2/pricing/on-demand/ (seção Data Transfer) |

## Preços unitários usados

| Item | `sa-east-1` | `us-east-1` |
|---|---|---|
| Fargate x86, vCPU-hora | 0,0696 | 0,04048 |
| Fargate x86, GB-hora | 0,0076 | 0,004445 |
| Fargate ARM64, vCPU-hora | 0,0557 | 0,03238 |
| Fargate ARM64, GB-hora | 0,00612 | 0,00356 |
| ALB, hora | 0,034 | 0,0225 |
| ALB, LCU-hora | 0,011 | 0,008 |
| NAT gateway, hora | 0,093 | 0,045 |
| NAT gateway, GB processado | 0,093 | 0,045 |
| IPv4 público, hora | 0,005 | 0,005 |
| VPC endpoint de interface, hora por AZ | 0,021 | 0,01 |
| CloudWatch Logs, GB ingerido (Standard) | 0,90 | 0,50 |
| CloudWatch Logs, GB-mês armazenado | 0,0408 | 0,03 |
| Métrica customizada, mês (primeiras 10 mil) | 0,30 | 0,30 |
| Alarme, métrica-mês (resolução padrão) | 0,135 | 0,10 |
| Alarme composto, mês | 0,675 | 0,50 |
| Segredo, mês | 0,40 | 0,40 |
| Secrets Manager, 10 mil chamadas | 0,05 | 0,05 |
| CMK KMS, mês | 1,00 | 1,00 |
| ECR, GB-mês | 0,10 | 0,10 |
| WAF: Web ACL / regra / milhão de requisições | 5,00 / 1,00 / 0,60 | 5,00 / 1,00 / 0,60 |
| Transferência para a internet, GB (após a franquia) | 0,15 | 0,09 |

## Premissas

| Premissa | dev | prod |
|---|---|---|
| Tasks (0,5 vCPU, 1 GB, x86) 24×7, 730 h/mês | 1 | 2 (mínimo; picos do autoscaling não incluídos) |
| NAT gateways | 1 | 2 |
| GB processados pelo NAT (chamadas ao parceiro, APIs da AWS; camadas do ECR vão pelo endpoint S3, grátis) | 5 | 20 |
| IPv4 públicos (2 do ALB, 1 por NAT) | 3 | 4 |
| LCU médio do ALB (tráfego baixo) | 0,1 | 0,5 |
| Logs ingeridos por mês (aplicação + flow logs só `REJECT` + WAF no prod) | 1,5 GB | 9 GB |
| Logs armazenados (retenção 14 / 30 dias) | 0,5 GB | 4 GB |
| Métricas customizadas: 8 dos metric filters + ~20 do Container Insights (contagem estimada; varia com o número de tasks) | 28 | 28 |
| Métricas em alarmes (5xx usa 3, tasks usa 2, burn rate usa 8, demais 1 cada) + 2 compostos | 18 + 2 | 18 + 2 |
| Segredos (token + API key); leituras com cache de 300 s por task | 2 | 2 |
| Imagens no ECR (camadas compartilhadas) | ~1 GB | ~1 GB |
| WAF (Web ACL + 3 regras, 1 milhão de requisições/mês) | desligado | ligado |
| Transferência para a internet (respostas pequenas) | dentro da franquia mensal gratuita de 100 GB da AWS | idem |
| Dashboards | 2 por conta, dentro do nível gratuito de dashboards do CloudWatch | idem |
| CMK | não (`use_customer_managed_kms = false`) | não |

## Estimativa mensal detalhada em `sa-east-1`

A região padrão agora é `us-east-1` (ADR 022); os totais dela estão na seção seguinte. A tabela detalhada abaixo foi montada para `sa-east-1` e serve de referência da composição do custo, que é a mesma nas duas regiões.

Fórmula geral: preço unitário × quantidade × 730 h (itens por hora) ou × volume (itens por GB/chamada).

| Recurso | Fórmula (dev) | dev | prod |
|---|---|---|---|
| Fargate | 1 × (0,5 × 0,0696 + 1 × 0,0076) × 730 | 30,95 | 61,90 |
| ALB | 0,034 × 730 + 0,1 × 0,011 × 730 | 25,62 | 28,84 |
| NAT gateway | 1 × 0,093 × 730 + 5 × 0,093 | 68,36 | 137,64 |
| IPv4 público | 3 × 0,005 × 730 | 10,95 | 14,60 |
| CloudWatch Logs | 1,5 × 0,90 + 0,5 × 0,0408 | 1,37 | 8,26 |
| CloudWatch métricas | 28 × 0,30 | 8,40 | 8,40 |
| CloudWatch alarmes | 18 × 0,135 + 2 × 0,675 | 3,78 | 3,78 |
| Secrets Manager | 2 × 0,40 + (1 × 288 × 2 × 30) × 0,05 / 10 000 | 0,89 | 0,97 |
| KMS | chaves gerenciadas pela AWS, sem custo de chave; requisições dentro da franquia | 0,00 | 0,00 |
| ECR | 1 × 0,10 | 0,10 | 0,10 |
| WAF | 5 + 3 × 1 + 1 × 0,60 | 0,00 | 8,60 |
| S3 (state; access logs do ALB no prod) | centavos | ~0,05 | ~0,15 |
| Transferência de dados | dentro da franquia | 0,00 | 0,00 |
| **Total estimado** | | **~150** | **~273** |

**Leitura**: no dev, **NAT + ALB + IPv4 somam ~US$ 104 (69%)**, e só ~US$ 31 são computação. O custo é dominado por recursos fixos de rede, não pelo serviço.

## Estimativa em `us-east-1` (região padrão)

Com as mesmas premissas: **dev ~US$ 92** e **prod ~US$ 162** por mês, cerca de **39% e 41% mais barato** que em `sa-east-1`. Fargate (~42% mais barato por vCPU), NAT (~52%) e ALB (~34%) explicam quase tudo. Por isso a região padrão passou a ser `us-east-1` (ADR 022); trocar de região é mudar `region`, o `backend.hcl` e o bucket de state.

## Recomendações de FinOps

| # | Recomendação | Economia estimada | Estado |
|---|---|---|---|
| 1 | **Um NAT só em ambientes não produtivos** (`nat_gateway_count = 1`) | 1 NAT = ~US$ 67,89/mês por ambiente | feito no dev |
| 2 | **Destruir o dev fora de uso** (`terraform destroy`; recriar leva minutos). Como NAT, ALB e IPv4 cobram por hora existindo, isso economiza mais que escalar a zero | até ~US$ 150/mês | processo documentado ("Como destruir") |
| 3 | **Escala agendada a zero no dev** (Application Auto Scaling `scheduled action`, por exemplo 12 h × 22 dias úteis) | Fargate de 30,95 para ~11,19 (~US$ 20/mês); não reduz NAT/ALB | próximo passo: `aws_appautoscaling_scheduled_action` no módulo `ecs-service` |
| 4 | **Retenção de logs curta** (14 dias dev, 30 prod) e flow logs só de `REJECT` | Flow logs `ALL` podem multiplicar a ingestão; a 0,90/GB é o item de log que mais cresce | feito |
| 5 | **Lifecycle do ECR** (20 imagens; sem tag expira em 7 dias) | Evita crescimento linear do armazenamento | feito |
| 6 | **Graviton/ARM64 no Fargate**: disponível em `sa-east-1` (usos `SAE1-Fargate-ARM-*` na lista de preços) | ~20% no Fargate: ~US$ 6,15 por task/mês (dev de 150,42 para 144,26) | variável `cpu_architecture` pronta; falta build multi-arquitetura no CI (`docker buildx --platform linux/arm64`) |
| 7 | **Compute Savings Plans** para a carga estável do prod (mínimo de 2 tasks 24×7) | Desconto sobre o Fargate em troca de compromisso de 1 ou 3 anos; vale quando o prod estiver estável | recomendação |
| 8 | **Endpoints de interface x NAT**: 4 endpoints (ECR API, ECR DKR, Secrets Manager, Logs) × 2 AZs = 0,021 × 730 × 8 = **~US$ 122,64/mês**, contra **~US$ 67,89** de um NAT, e o NAT continua necessário para chegar ao parceiro | Endpoints de interface **não** compensam neste tamanho; o endpoint de **gateway** do S3 (grátis) já tira o tráfego de camadas de imagem do NAT | decidido (ADR 008) |
| 9 | **WAF só no prod** | US$ 8,60/mês por ambiente | feito (ADR 017) |
| 10 | **Infracost no PR** mostra a diferença de custo antes do merge | Evita surpresa | pronto (`INFRACOST_API_KEY`) |
| 11 | **AWS Budgets** com alerta em 80% e 100% de um teto mensal | Detecção precoce | recomendação (não é recurso do projeto; é configuração da conta) |
