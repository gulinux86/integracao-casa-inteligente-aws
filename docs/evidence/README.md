# Evidências

Provas de comportamentos que só uma execução real mostra (lista em [ARCHITECTURE.md](../ARCHITECTURE.md#o-que-só-uma-execução-real-prova-evidências-para-docsevidence)). O repositório é público: ID da conta AWS, identificador do ALB e números de série dos dispositivos aparecem mascarados, e nenhum arquivo contém o token do parceiro ou a API key.

| Arquivo | O que prova |
|---|---|
| [2026-12-18-pipeline.md](2026-12-18-pipeline.md) | CI verde no PR, comentário do `terraform plan` atualizado a cada push, merge na `main` sem apply, deploy manual com smoke test verde e rollback pulado, imagem de 119 MB sem vulnerabilidades HIGH/CRITICAL, environments e proteção da `main` |
| [2026-12-18-smoke-api.md](2026-12-18-smoke-api.md) | `/health` 200; `/dispositivos` 401 sem chave e com chave inválida; 200 com a lista real de dispositivos do parceiro |
| [2026-12-18-logs.md](2026-12-18-logs.md) | Logs JSON correlacionados pelo `requestId`; nenhuma ocorrência do token, da API key ou de `Bearer` nos logs |
| [2026-12-21-camadas-e-smoke.md](2026-12-21-camadas-e-smoke.md) | Deploy com as camadas `foundation` e `workload` (cada uma com state próprio), gate de segredos barrando um deploy, smoke test repetido, caminho da requisição nos logs e o alarme `secret-access-failure` disparando e voltando sozinho |
| [2026-12-18-aws-runtime.md](2026-12-18-aws-runtime.md) | Service ECS estável com circuit breaker e rollback, task definition endurecida, target saudável, segredos sem valor exposto, alarmes em `OK` e dashboard |

## Ainda sem evidência

- **Environment `prod`**: não é provisionado, por decisão de custo. O código e o pipeline estão prontos e o environment exige o revisor (ver a seção 6 de [2026-12-18-pipeline.md](2026-12-18-pipeline.md)).
- **Rollback executado pelo workflow**: exige um deploy com `/health` quebrado de propósito num branch de teste. Em 2026-12-17 o passo chegou a rodar por um falso negativo do smoke test, mas falhou porque a revisão anterior já estava inativa; as duas causas foram corrigidas (ver [progress.md](../progress.md)).
- **Prints de tela** (aba Checks, comentário do plan, Code scanning): os dados equivalentes foram coletados pela API do GitHub e estão nos arquivos acima.
