# Arquitetura e operação: integração Casa Inteligente na AWS

Serviço Java 21 / Spring Boot com `GET /dispositivos`, que devolve sem alteração a lista de dispositivos da conta na API da plataforma Casa Inteligente, e `GET /health`. Roda em **ECS Fargate atrás de um ALB**, é provisionado com **Terraform** e entregue por **GitHub Actions com OIDC**. O token do parceiro fica só no **Secrets Manager** e é lido em tempo de execução.

Repositório: <https://github.com/gulinux86/integracao-casa-inteligente-aws>. Este documento é o resumo; o detalhe de cada tema está nos documentos citados, todos no repositório.

## 1. Diagrama

![Arquitetura](arquitetura.png)

Caminho de uma requisição: cliente → (WAF, no prod) → ALB em sub-redes públicas → task Fargate em sub-rede privada, em 2 AZs → NAT → API do parceiro. O token é lido do Secrets Manager pela task role; os logs JSON vão para o CloudWatch, onde viram métricas, alarmes e dashboard. Não há porta administrativa, ECS Exec nem bastion.

## 2. Componentes

| Camada | O que tem |
|---|---|
| Serviço | Spring Boot, imagem multi-stage com runtime distroless, usuário não-root, raiz somente leitura, sem capabilities. Timeouts, retry com backoff e jitter, circuit breaker (Resilience4j). API key em `/dispositivos` |
| Rede | VPC com 2 AZs, sub-redes públicas (ALB, NAT) e privadas (tasks), 1 NAT no dev e 1 por AZ no prod, endpoint S3, flow logs |
| Computação | ECS Fargate, autoscaling por CPU e por requisições, circuit breaker de deploy com rollback |
| Segredos | Secrets Manager com KMS; o Terraform cria o segredo **sem valor**, então o token nunca está no state, no plan, na imagem nem no repositório |
| Observabilidade | Logs JSON com credenciais mascaradas, metric filters, alarmes com link para o runbook (5xx, latência, token expirado, circuit breaker aberto, falha ao ler segredo, tasks e hosts não saudáveis, burn rate do SLO), dashboard de SLIs e SLO de 99,5% em 30 dias |
| Proteção | WAF com regras gerenciadas e limite por IP (prod), API key validada em tempo constante |

## 3. Infraestrutura como código

O Terraform tem três camadas, cada uma com o próprio state remoto (S3 com lock nativo, criptografado), no mesmo modelo do projeto `eks-terraform`:

| Camada | Conteúdo | State |
|---|---|---|
| `infra/bootstrap` | bucket de state, provedor OIDC, roles de plan e deploy, permissions boundary | local, aplicado uma vez |
| `infra/foundation` | rede e cluster ECS | `foundation/<env>/terraform.tfstate` |
| `infra/workload` | ECR, segredos, WAF, ALB, service ECS, observabilidade | `workload/<env>/terraform.tfstate` |

O workload só lê as saídas do foundation (`terraform_remote_state`); um script confere esse contrato no CI. Os ambientes `dev` e `prod` usam o mesmo código, com `environments/<env>/terraform.tfvars` diferentes. Só o dev é aplicado; o prod é validado em todo PR.

## 4. Pipeline (GitHub Actions)

- **Pull request**: build e testes (Maven, 43 testes com WireMock), hadolint, gitleaks, `trivy fs`, build da imagem com `trivy image` (falha em HIGH ou CRITICAL), `fmt`/`validate`/`tflint`, `trivy config` e `checkov`, e o **`terraform plan` de cada camada comentado no PR**, com uma role somente leitura.
- **Deploy** (`terraform-deploy`, só manual): escolhe ambiente e camada; repete os gates; build e push da imagem com tag = SHA do git; `plan -out` e apply do plan salvo; smoke test e rollback para a task definition anterior se algo falhar. O prod exige aprovação no GitHub Environment.
- **Destroy** (`terraform-destroy`, só manual): confirmação digitada; destrói workload e depois foundation.
- **Credenciais**: só OIDC, sem chave AWS. A role de deploy só é emitida para jobs presos ao environment e só cria recursos com o prefixo do projeto e o permissions boundary.

## 5. Principais decisões

| Decisão | Por quê | Custo aceito | ADR |
|---|---|---|---|
| ECS Fargate em vez de EKS | um serviço só; sem control plane pago nem cluster para operar | menos portabilidade | 002 |
| Região `us-east-1` | região padrão da conta; ~40% mais barato que `sa-east-1` | latência maior até o parceiro | 022 |
| Camadas `foundation` e `workload`, cada uma com state próprio | menor *blast radius* (deploy da aplicação não toca rede nem cluster), manutenção mais fácil, plans menores e locks independentes; mesmo padrão do `eks-terraform` | dois states e ordem de apply/destroy | 023 |
| Segredo sem valor no Terraform, lido em runtime | token fora do state; troca sem deploy | chamada ao Secrets Manager (com cache de 5 min) | 010 |
| Deploy rolling com circuit breaker, smoke test e rollback | Terraform continua dono do service | sem blue/green nem canário | 012, 018 |
| `/health` sem chamar o parceiro | queda do parceiro não recicla as tasks | `/health` não mede a dependência | 011 |
| Métricas por metric filters nos logs | sem SDK nem chamadas pagas; padrões testados no CI | formato do log vira contrato | 015 |
| API key na aplicação, WAF só no prod | simples; WAF tem custo fixo | chave compartilhada; dev sem WAF | 016, 017 |
| 1 NAT no dev, `prod` não provisionado | custo | saída do dev em uma AZ; prod só com plan | 008, 019 |
| Tracing distribuído não implementado | um único salto; correlação por `requestId` | sem trace entre serviços | 014 |

Estimativa mensal em `us-east-1`: **dev ~US$ 92** e **prod ~US$ 162**, dominados por NAT, ALB e IPv4. Por isso o dev é destruído fora de uso.

## 6. Como subir

Pré-requisitos: Terraform >= 1.10, AWS CLI v2 e credenciais de administrador no terminal (só para o bootstrap).

1. **Bootstrap** (uma vez):

   ```bash
   terraform -chdir=infra/bootstrap init
   terraform -chdir=infra/bootstrap apply
   terraform -chdir=infra/bootstrap output   # state_bucket_name, plan_role_arn, deploy_role_arn
   ```

2. **GitHub**: secrets `AWS_PLAN_ROLE_ARN`, `AWS_DEPLOY_ROLE_ARN` e `TF_STATE_BUCKET` com essas saídas; environments `dev` e `prod` restritos à `main`, `prod` com revisor.
3. **Ambiente**: Actions → `terraform-deploy` → `environment: dev`, `layer: both`. Cria rede e cluster, depois ECR, imagem, ALB e service.
4. **Segredos**: gerar o token na plataforma (**Contas → Token Temporário**) e gravá-lo lendo da entrada padrão, para não ficar no histórico do shell; o mesmo para a API key dos clientes:

   ```bash
   aws secretsmanager put-secret-value --secret-id <arn do segredo> --secret-string file:///dev/stdin
   ```

5. **Teste**: `/health` responde 200; `/dispositivos` responde 401 sem `X-API-Key` e 200 com a chave.

## 7. Troca do token

O token expira em no máximo 2 horas. A troca é manual, por decisão: gerar um token novo em Contas → Token Temporário e repetir o passo 4. Não precisa de deploy: a aplicação guarda o token em cache por 5 minutos e, ao receber 401 do parceiro, relê o segredo e repete a chamada uma vez. O alarme `upstream-unauthorized` avisa quando o token venceu. Procedimento completo em `docs/token-rotation.md`.

## 8. Como destruir

1. Actions → `terraform-destroy` → `environment: dev`, `layer: both`, `confirm: dev`. Destrói o workload e depois o foundation, e lista no resumo o que sobrou com a tag do ambiente.
2. Para remover tudo, inclusive o bootstrap: esvaziar o bucket de state (com as versões), retirar o `prevent_destroy` do bucket e rodar `terraform -chdir=infra/bootstrap destroy`. Passo a passo em `docs/ARCHITECTURE.md`.
3. Conferência final:

   ```bash
   aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=casa-inteligente
   ```

## 9. Onde está o detalhe

| Tema | Documento |
|---|---|
| Arquitetura completa, rede, IAM, modelo de ameaças | `docs/ARCHITECTURE.md` |
| 23 decisões registradas | `docs/adr/` |
| Incidentes: diagnóstico e mitigação | `docs/runbook.md` |
| Post-mortem simulado (token expirado) | `docs/postmortem-simulado.md` |
| SLIs, SLO e burn rate | `docs/slo.md` |
| Custo e FinOps | `docs/custo-finops.md` |
| Evidências de execução real | `docs/evidence/` |
| Uso de IA (SDD com OpenSpec) | `docs/ai-usage-log.md`, `openspec/` |
