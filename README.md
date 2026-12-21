# integracao-casa-inteligente-aws

Serviço Java 21 / Spring Boot que expõe `GET /dispositivos` (lista de dispositivos da conta na API do parceiro "Casa Inteligente", devolvida sem alteração) e `GET /health`, publicado na AWS em **ECS Fargate atrás de um ALB**, provisionado com **Terraform** e entregue por **GitHub Actions com OIDC**. O token do parceiro fica só no **Secrets Manager** e é lido em tempo de execução.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `service/` | Aplicação, testes (WireMock) e Dockerfile |
| `mock/wiremock/`, `docker-compose.yml` | Ambiente local com o parceiro simulado |
| `infra/bootstrap` | Bucket de state, roles OIDC do GitHub, permissions boundary (state local) |
| `infra/foundation` | Camada base, com state próprio: módulos `network` e `ecs-cluster`; `environments/{dev,prod}` |
| `infra/workload` | Camada da aplicação, com state próprio, que lê o foundation: `ecr`, `secrets`, `waf`, `alb`, `ecs-service`, `observability`; `environments/{dev,prod}` (ADR 023) |
| `.github/workflows` | `ci.yml`, `terraform-plan.yml`, `terraform-deploy.yml`, `terraform-destroy.yml`, `security-scan.yml`, `lint.yml` e os reutilizáveis `_terraform-validate.yml`, `_security-scan.yml` (mesmo modelo do `eks-terraform`) |
| `docs/` | Resumo de arquitetura e operação (o PDF da entrega: `arquitetura-e-operacao.md`), arquitetura completa, ADRs, runbook, SLO, custo, troca do token, post-mortem simulado, evidências de execução real e registro de uso de IA |
| `openspec/` | Especificações e histórico das mudanças |

## Rodar localmente

Requer Docker. Nenhuma credencial é necessária.

```bash
make local-up                      # serviço + WireMock; use SERVICE_PORT=18080 se a 8080 estiver ocupada
curl localhost:8080/health
curl localhost:8080/dispositivos
make local-down
```

Testes e verificações (o que o CI roda): `make test`, `make validate`, `make contract`, `make lint`, `make scan`. Ferramentas ausentes rodam via Docker. PDF do documento de arquitetura e operação, o resumo em [`docs/arquitetura-e-operacao.md`](docs/arquitetura-e-operacao.md): `make docs-pdf` (usa a imagem `pandoc/extra`; gera `dist/arquitetura-e-operacao.pdf`).

## Subir e destruir na AWS

Os comandos exatos, na ordem, estão em [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md#como-subir-comandos-do-usuário) (bootstrap, primeiro apply do dev, imagem, segredos, smoke test) e em [Como destruir](docs/ARCHITECTURE.md#como-destruir-na-ordem). Este repositório nunca roda `apply` nem `destroy` sozinho fora do pipeline, e o pipeline só aplica com `APPLY_ENABLED=true`.

## Documentação

[Arquitetura e operação](docs/ARCHITECTURE.md) · [ADRs](docs/adr/README.md) · [Runbook](docs/runbook.md) · [SLO](docs/slo.md) · [Custo e FinOps](docs/custo-finops.md) · [Troca do token](docs/token-rotation.md) · [Post-mortem simulado](docs/postmortem-simulado.md) · [Questões em aberto](docs/open-questions.md) · [Progresso](docs/progress.md) · [Uso de IA](docs/ai-usage-log.md) · [Notas de entrevista](docs/interview-notes.md)
