# Registro de uso de IA

> **Como ler este arquivo.** As seções 1 a 4 foram escritas pelo assistente de IA que gerou o repositório e descrevem só o que aconteceu nas sessões de geração. A **seção 5 é reservada ao autor humano**, que deve registrar ali, com as próprias palavras, o que revisou, corrigiu ou rejeitou. Nenhuma correção humana foi inventada aqui.

## 1. Ferramentas e fluxo

- **Assistente**: Claude Code (modelo Claude Opus), num terminal Linux. Nas mudanças 01 a 07, sem credenciais AWS. A partir da 08, com as credenciais do autor no terminal, usadas para aplicar o bootstrap, rodar `terraform plan` e conferir recursos na conta. Os ambientes só foram criados e destruídos pelos workflows, disparados pelo autor.
- **Fluxo spec-driven com OpenSpec** (CLI 1.3.1): para cada uma das 12 mudanças, o assistente criou `proposal.md`, specs (requisitos com DEVE/SHALL e cenários QUANDO/ENTÃO), `design.md` e `tasks.md` em `openspec/changes/`, implementou, rodou as verificações, arquivou (`openspec archive`) e fez um commit local. As specs consolidadas ficam em `openspec/specs/`; o histórico, em `openspec/changes/archive/`.
- **Instrução de entrada**: um briefing escrito pelo autor (contexto do case, critérios, requisitos RT01–RT12, regras rígidas, decisões já tomadas e a lista das 7 primeiras mudanças). As mudanças 08 a 12 e as correções seguintes saíram de pedidos do autor e de falhas encontradas nas execuções reais. O texto do case não foi copiado para o repositório.
- **Entrega por PR**: a partir da mudança 08, cada mudança foi para um branch e um pull request, com os checks do CI; a `main` é protegida e os merges foram feitos pelo autor.

## 2. O que a IA fez, por mudança

| Mudança | Produzido | Verificado pela IA |
|---|---|---|
| 01 base e state | estrutura, Makefile, pre-commit, bootstrap (bucket, roles OIDC, boundary), ADRs 001–004 | `terraform validate`, `tflint`, `checkov` |
| 02 serviço | Spring Boot, resiliência, token em runtime, logs mascarados, Dockerfile, compose, ADRs 005–006 | `mvn verify` (26 testes), `trivy image`, `hadolint`, `docker compose` + `curl` |
| 03 IaC | 5 módulos, envs dev/prod, token-rotation, checkov-findings, ADRs 007–011 | `validate`, `fmt`, `tflint`, `checkov`, `trivy config` |
| 04 CI/CD | 3 workflows, CODEOWNERS, template de PR, Dependabot, ADRs 012–013 | `actionlint` |
| 05 observabilidade | módulo observability, script dos metric filters, slo.md, ADRs 014–015 | `validate`, `checkov`, script contra logs reais |
| 06 extras | WAF, API key, modelo de ameaças, ADRs 016–018 | `mvn verify` (38 testes), `validate`, `checkov`, `trivy` |
| 07 docs | arquitetura, runbook, post-mortem, custo, este arquivo, notas de entrevista, ADRs 019–020, PDF | links, Mermaid, `make docs-pdf`, busca de marcadores pendentes |
| 08 pipeline | workflows no modelo do repositório `eks-terraform` do autor (deploy por `workflow_dispatch`, environments `dev` e `prod`), `backend.hcl` por ambiente, trust OIDC por environment, ADR 021 | `actionlint`, `terraform plan` real do dev, trust conferido na AWS, `gitleaks` antes de tornar o repositório público |
| 09 imagem | runtime distroless Debian 13 com JRE do `jlink`, teste de inicialização do contêiner no CI, gate do `trivy` em HIGH | `trivy image` no CI do PR (0 achados) |
| 10 região | `us-east-1` e o formato imutável do `sub` do OIDC, ADR 022 (substitui o 003) | `terraform plan` real em `us-east-1`, Resource Groups Tagging API (nada em `sa-east-1`) |
| 11 parceiro | chamada em `POST` com corpo JSON, stubs e testes no novo contrato | `mvn verify` (43 testes), smoke test com o token real |
| 12 camadas | `infra/foundation` e `infra/workload` com state próprio, módulo `ecs-cluster`, contrato por `terraform_remote_state` com `postcondition`, `scripts/check-layer-contract.sh`, entrada `layer` nos workflows, ADR 023 | `fmt`, `validate`, `tflint`, `trivy config`, `actionlint`, `shellcheck`, script de contrato com caso de falha |
| depois da 11 | evidências em `docs/evidence/`, mascaramento do ID da conta nos workflows, correção do destroy (PRs #11 e #12), ajustes de documentação (PR #13) | execuções reais de deploy e destroy, varredura dos logs do Actions |
| depois da 12 | resumo do PDF em poucas páginas, decisões por eixo de avaliação, testes da API e procedimento completo (PRs #21, #22, #24 a #26), ADR 018 revisado com fontes (PR #23), log com o nome do segredo (PR #27), evidência de 2026-12-21 | `make docs-check`, gitleaks, `mvn verify` (46 testes), deploy e smoke test reais |

## 3. Correções que a própria IA fez durante a verificação

Registradas porque mostram onde a primeira versão estava errada e o que pegou o erro:

- **Imagem base**: a distroless Debian 12 tinha 2 CVEs CRITICAL (`zlib1g` sem correção, `libbrotli1`); trocada pela Debian 13 depois do `trivy image`.
- **Dependência transitiva**: o AWS SDK trazia `apache5-client` → `httpcore5` com 2 CVEs HIGH; excluído em favor do `url-connection-client`.
- **Mascaramento de log**: o `requestId` (UUID) era mascarado como se fosse token; percebido no `docker compose` e corrigido com teste.
- **Spring Boot 4**: `RestClient.Builder` não é mais autoconfigurado sem starter próprio; o health trazia grupos de probes do Kubernetes. Corrigidos pelos testes de integração.
- **Política de deploy**: `s3:*` nos buckets de log do ALB apontado pelo `trivy config`; trocado por ações explícitas.
- **Workflows**: um `run:` com `:` quebrava o YAML e havia avisos do shellcheck; corrigidos pelo `actionlint`.
- **Porta 8080 ocupada** na máquina de desenvolvimento: compose passou a aceitar `SERVICE_PORT`.

A partir da mudança 08, as execuções reais na AWS e no GitHub pegaram erros que as verificações locais não pegavam:

- **Política de deploy**: passou do limite de 6.144 caracteres de uma política gerenciada no primeiro apply do bootstrap; dividida em duas.
- **OIDC**: o primeiro deploy falhou com `Not authorized to perform sts:AssumeRoleWithWebIdentity`, porque o GitHub passou a usar um formato imutável no `sub`; o trust aceita os dois formatos.
- **Imagem**: a contagem da mudança 07 estava errada (9 CVEs HIGH, não 0); a mudança 09 trocou a base.
- **Permissões no primeiro deploy**: ações autorizadas no recurso "pai" ou sem suporte a tags (sub-rede, NAT, regras de SG, `PutCompositeAlarm`); conferidas no simulador do IAM e no CloudTrail.
- **`/tmp` no Fargate**: o Tomcat não iniciava porque o volume nascia `root 0755`; o Dockerfile declara `VOLUME ["/tmp"]` e o teste do CI monta `/tmp` como volume.
- **Smoke test e rollback**: o smoke test não esperava o fim do rollout e deu falso negativo; o rollback tentou voltar para uma task definition já inativa. Os dois passos foram corrigidos.
- **Contrato do parceiro**: o serviço chamava a listagem em `GET`, por suposição; o parceiro respondeu 500 com o token real e a mudança 11 passou para `POST`.
- **ID da conta**: aparecia em ARNs no comentário do `terraform plan` e nos logs do Actions; os workflows passaram a mascará-lo e os comentários e logs antigos foram apagados.
- **Comando do retorno da API**: o procedimento do PDF usava `curl -D - ... | jq .`; com `-D -` os cabeçalhos iam junto com o corpo e o `jq` falhava. O operador percebeu ao rodar; trocado por `-D /dev/stderr` e testado contra o dev.
- **Falso positivo do gitleaks**: um exemplo de chave inválida escrito literalmente em `curl -H "X-API-Key: ..."` disparou a regra `curl-auth-header` no PR e, por alguns minutos, barrou um deploy (fora de PR o gitleaks varre todos os branches). Trocado por uma variável, como a evidência de 2026-12-18 já fazia.
- **Log com o segredo errado**: o `SecretsManagerTokenProvider` lia os dois segredos com a mensagem fixa "partner token"; o alarme real de 2026-12-21 mostrou o problema. Corrigido com o campo `secret`.
- **ADR 018 desatualizado**: a IA escreveu o ADR em 2026-12-17 comparando o rolling só com o blue/green do CodeDeploy, sem considerar o blue/green nativo do ECS (lançado em 2025). Em 2026-12-21, a pedido do autor, a documentação atual da AWS e do provider Terraform foi conferida: o principal motivo do ADR (o Terraform perde o controle do service) só vale para o CodeDeploy. O ADR foi revisado, com fontes, e a decisão de não implementar foi mantida por outros motivos.
- **Bloco `check` na mudança 12**: a primeira versão usava um bloco `check` para recusar um state do foundation de outro ambiente; na revisão, a IA notou que `check` só gera aviso e trocou por um `postcondition` no `terraform_remote_state`, que reprova o plan.
- **Destroy**: parou ao desassociar o EIP do NAT (permissão autorizada sem as tags); repetido, recriou recursos pelo passo que desliga as proteções. Os recursos recriados foram apagados e o passo passou a abortar se o plan criaria algo.

## 4. Sugestões descartadas pela IA, com motivo

- **Actions oficiais do Trivy, gitleaks e checkov**: trocadas por imagens fixadas por digest para reduzir código de terceiros com acesso ao token do job (ADR 013).
- **Spring Boot 4.2** (mais recente): descartado porque o starter do Resilience4j 2.4.0 declara compatibilidade com a 4.0 (ADR 005).
- **Blue/green com CodeDeploy e tracing com ADOT**: avaliados e não feitos (ADRs 018 e 014).
- **Endpoints de interface no lugar do NAT**: mais caros neste tamanho e não eliminam o NAT (ADR 008).

## 5. Revisão humana (reservada ao autor)

> Decisões e revisões confirmadas pelo autor. A IA ajudou a redigir as linhas a partir das sessões; cada motivo é do autor.

| Data | Arquivo ou mudança | O que o revisor fez | Motivo |
|---|---|---|---|
| 2026-12-17 | Orquestração (ADR 002) | Decidiu usar ECS Fargate em vez de EKS | Custo: o EKS cobra o control plane por cluster e traz mais trabalho de operação (upgrades, add-ons), sem ganho para um único serviço |
| 2026-12-17 | Região (ADR 003 → ADR 022, mudança 10) | Discordou da região `sa-east-1` escolhida pela IA e pediu `us-east-1` antes do primeiro deploy | `sa-east-1` não era a região padrão da conta; `us-east-1` é a mesma dos outros projetos (como o `eks-terraform`) e reduz o custo estimado em cerca de 40%. Aceitou a latência maior até a API do parceiro |
| 2026-12-17 | Pipeline (mudança 08, ADR 021) | Pediu que os workflows seguissem o modelo do repositório `eks-terraform` do autor: deploy só por `workflow_dispatch`, environments com revisor no `prod` | Padronizar com o que já usa |
| 2026-12-17 | Conta AWS | Aplicou o bootstrap, disparou os deploys e destroys do dev na própria conta | A IA não tinha como criar o ambiente sem a conta do autor |
| 2026-12-18 | Contrato do parceiro (mudança 11) | Com o token real, viu o parceiro responder 500; consultou a documentação do parceiro e confirmou `POST` com corpo JSON e validade de 2 h do token | O mock tinha sido escrito sobre uma suposição errada |
| 2026-12-18 | Workflows e PRs #7 a #10 | Não aceitou o ID da conta no repositório: pediu o mascaramento nos workflows, a remoção dos comentários antigos e a exclusão dos logs com o ID | Repositório público expunha a conta |
| 2026-12-18 | `docs/evidence/` | Capturou as evidências do pipeline, do smoke test e da AWS | Evidência de execução real |
| 2026-12-20 | Escopo | Recusou extras sugeridos pela IA (plan de `prod`, teste de carga k6, renovação automática do token) | Fazer só o que o enunciado pede |
| 2026-12-20 | `docs/token-rotation.md` | Corrigiu o caminho para Contas → Token Temporário e decidiu manter a troca do token manual | O token expira em no máximo 2 h; a troca manual facilita os testes, sem depender de um endpoint de renovação não verificado |
| 2026-12-20 | Ambiente `prod` | Decidiu não provisionar o `prod` | Custo; o enunciado aceita plan e evidências no lugar do ambiente |
| 2026-12-21 | Camadas do Terraform (mudança 12, ADR 023) | Discordou de rede e aplicação na mesma raiz e no mesmo state por ambiente (`infra/envs/<env>`, state `<env>/terraform.tfstate`, cluster dentro do `ecs-service`) e pediu a refatoração para `infra/foundation` (rede e cluster) e `infra/workload` (aplicação), cada uma com o próprio state, como no projeto `eks-terraform` do autor. Destruiu o dev antes, para não precisar migrar state | Reduzir o *blast radius*: um erro num deploy da aplicação não atinge a rede nem o cluster. Facilitar a manutenção: cada camada muda, é revisada e aplicada separadamente. Cada camada com o próprio state traz outras vantagens: plans menores e mais legíveis, locks independentes e a aplicação pode ser destruída e recriada sem tocar a base. Mesmo padrão do projeto `eks-terraform` |
| 2026-12-23 | `.trivyignore.yaml` (CVE-2026-146838) | Com o deploy barrado por uma CVE HIGH da glibc sem correção, escolheu aceitá-la temporariamente, com justificativa e expiração em 30 dias, em vez de `--ignore-unfixed` ou de trocar a imagem base | Sem correção disponível e risco baixo para o serviço; manter o gate ativo e a exceção visível, com prazo para revisar |
| sempre | Repositório | Manteve a `main` protegida e fez pessoalmente o merge de todos os PRs, depois dos checks | Revisão antes do merge |
