# SLIs, SLO e error budget de `/dispositivos`

## SLI, SLO e SLA

- **SLI** (indicador): uma medida da experiência do usuário, como a fração de requisições bem-sucedidas.
- **SLO** (objetivo): a meta interna para um SLI numa janela, como 99,5% em 30 dias. Orienta decisões de engenharia (quando parar features e cuidar de confiabilidade).
- **SLA** (acordo): um compromisso contratual com o cliente, com penalidade. Fica **abaixo** do SLO, para haver margem. Este serviço não oferece SLA.

## SLIs

| SLI | Definição | Fonte | Onde ver |
|---|---|---|---|
| Disponibilidade | requisições a `/dispositivos` com status < 500 ÷ total de requisições a `/dispositivos` | metric filters `DevicesRequests` e `DevicesErrors` sobre os logs JSON da aplicação | dashboard `casa-inteligente-<env>-slis`, painel "Disponibilidade /dispositivos" |
| Disponibilidade vista pelo ALB (complementar) | respostas não-5xx ÷ total, incluindo 5xx gerados pelo próprio ALB (sem targets saudáveis, timeout) | `RequestCount`, `HTTPCode_Target_5XX_Count`, `HTTPCode_ELB_5XX_Count` | painel "Disponibilidade do ALB" |
| Latência | p95 (e p50/p99) do tempo de resposta | `TargetResponseTime` do ALB; `DevicesLatency` da aplicação | painéis de latência |

4xx do cliente não contam como erro. O 503 por falha do parceiro **conta**: do ponto de vista do usuário, `/dispositivos` falhou.

## SLO proposto

| Objetivo | Meta | Janela |
|---|---|---|
| Disponibilidade de `/dispositivos` | **99,5%** | 30 dias móveis |
| Latência de `/dispositivos` | **95% das requisições em menos de 2 s** | 30 dias móveis |

**Error budget** de disponibilidade: 0,5% das requisições. Em tempo, com tráfego uniforme: 0,005 × 30 dias × 24 h × 60 min = **216 minutos** de indisponibilidade total por mês.

Por que 2 s: o timeout de leitura do parceiro é 5 s e há até 3 tentativas; o p95 saudável fica bem abaixo de 1 s (proxy de uma chamada). 2 s separa "parceiro lento" de "normal" sem alarmar com ruído.

## A dependência do parceiro limita o que se pode prometer

`/dispositivos` só funciona se o parceiro funcionar. A disponibilidade máxima é aproximadamente o produto das disponibilidades em série: com o parceiro em 99,5% e o serviço sozinho em 99,9%, o teto é ~99,4%, **abaixo** do SLO. O SLA do parceiro não é conhecido (`docs/open-questions.md`), então:

- O SLO de 99,5% é uma proposta a revisar quando o SLA do parceiro for conhecido. Prometer mais que o parceiro é impossível.
- Para separar culpa de confiabilidade (não para relatar ao usuário), o dashboard mostra a taxa de falha do parceiro (`UpstreamFailures`, `UpstreamUnauthorized`). Um "SLO de componente" que exclui falhas do parceiro mede o que o time controla (deploy, capacidade, segredo, rede).
- Retry, circuit breaker e `Retry-After` não aumentam a disponibilidade do parceiro; eles reduzem a amplificação de falhas e devolvem erro rápido e claro.

## Política de error budget

| Situação | Ação |
|---|---|
| Budget restante > 50% | Ritmo normal de entregas. |
| Budget restante entre 0 e 50% | Mudanças de risco (infra, dependências) só com revisão extra; priorizar itens de confiabilidade do backlog. |
| Budget esgotado | Congelar deploys que não sejam correção ou confiabilidade até a janela de 30 dias recuperar; post-mortem obrigatório. |
| Um único incidente consome > 20% do budget | Post-mortem sem culpados, mesmo com budget restante. |
| Consumo causado pelo parceiro | Abrir chamado com o parceiro com os dados do dashboard; revisar timeouts e limiares do circuit breaker; não congela deploys do time. |

## Alertas por burn rate (implementados)

Burn rate é a velocidade de consumo do budget: 1x consome o budget exatamente em 30 dias. Os alarmes usam duas janelas (padrão do *SRE Workbook* do Google): a longa confirma que o gasto é relevante, a curta confirma que ainda está acontecendo.

| Alarme | Burn rate | Janelas | Limiar de erro | Budget consumido ao disparar | Resposta |
|---|---|---|---|---|---|
| `casa-inteligente-<env>-slo-burn-fast` | 14,4x | 1 h **e** 5 min | 7,2% | 2% em 1 h | Página imediata |
| `casa-inteligente-<env>-slo-burn-slow` | 6x | 6 h **e** 30 min | 3% | 5% em 6 h | Ticket no mesmo dia |
| (próximo passo) | 1x | 3 dias | 0,5% | 10% em 3 dias | Revisão semanal |

Implementação (`infra/workload/modules/observability/alarms.tf`): quatro alarmes de metric math (`IF(requests >= 20, 100 * errors / requests, 0)`) com período igual à janela, combinados em dois **alarmes compostos** (`ALARM(longa) AND ALARM(curta)`) que notificam o SNS. O mínimo de 20 requisições evita alarme com tráfego quase zero (uma falha em 3 requisições seria 33%).

Limitação conhecida: um alarme com período de 1 h ou 6 h avalia janelas fechadas do CloudWatch, não uma janela deslizante perfeita. Para o volume deste serviço a aproximação é aceitável; uma solução exata usaria CloudWatch Application Signals (SLOs gerenciados) ou um coletor externo.

## Lacunas e próximos passos

- Requisições que nunca chegam à aplicação (ALB sem targets) não aparecem no SLI da aplicação; por isso o painel do ALB existe. Um canário sintético (CloudWatch Synthetics chamando `/dispositivos` a cada 5 min) mediria do lado de fora, ao custo de cada execução, e seria a fonte ideal.
- Tracing distribuído não foi implementado (ADR 014).
