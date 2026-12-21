# Post-mortem (SIMULADO): token do parceiro expirado

> **EXERCÍCIO SIMULADO.** Este incidente não aconteceu. Horários, números e pessoas são fictícios e servem para treinar o formato e validar o runbook. Formato sem culpados: o foco é o sistema e o processo, não quem errou.

| Campo | Valor |
|---|---|
| Data (fictícia) | 2026-11-20 |
| Duração do impacto | 42 minutos (09:12 a 09:54 BRT) |
| Severidade | SEV-2 (funcionalidade principal indisponível, sem perda de dados) |
| Ambiente | prod |
| Autor | responsável de plantão (papel fictício) |

## Resumo

O token temporário do parceiro expirou às 09:12. A partir daí, todas as chamadas a `/dispositivos` receberam 401 do parceiro; o serviço releu o segredo (que tinha o mesmo token expirado) e respondeu 502 `upstream-auth-failed`. O alarme de token expirado disparou às 09:17. O token foi trocado às 09:51 e o serviço voltou a responder 200 às 09:54, sem deploy.

## Impacto

- 100% das requisições a `/dispositivos` falharam por 42 minutos (~1.900 requisições, números fictícios).
- Error budget de 30 dias: 42 min de indisponibilidade total cerca de **19% dos 216 minutos** do mês.
- `/health` continuou 200; nenhuma task foi reciclada (comportamento desejado, ADR 011).

## Linha do tempo (BRT, fictícia)

| Hora | Evento |
|---|---|
| 09:12 | Token expira. Primeiro `upstream_token_refresh` seguido de `upstream_unauthorized` nos logs. |
| 09:17 | Alarme `casa-inteligente-prod-upstream-unauthorized` dispara (período de 5 min). E-mail para o plantão. |
| 09:18 | `slo-burn-fast` dispara (taxa de erro de 100% em 5 min e acima de 7,2% na última hora). |
| 09:24 | Plantão reconhece o alerta; abre o runbook, cenário 1. |
| 09:27 | Logs Insights confirma pares `upstream_token_refresh` → `upstream_unauthorized` com `upstreamStatus` 401; `describe-secret` mostra `LastChangedDate` de 7 dias antes. |
| 09:31 | Plantão não tem acesso ao portal do parceiro; procura quem tem. |
| 09:46 | Pessoa com acesso ao portal gera o token novo (página Contas, Token Temporário). |
| 09:51 | Token gravado com `put-secret-value` lendo de `/dev/stdin`. |
| 09:52 | Próxima chamada recebe 401, relê o segredo e passa a usar o token novo: 200. |
| 09:54 | Taxa de erro volta a 0; alarmes voltam a OK às 09:58. |

## Causa raiz

O token do parceiro é temporário e a troca era um passo manual **sem lembrete**: ninguém acompanhava a data de expiração, e o acesso ao portal do parceiro estava com uma única pessoa.

Fatores contribuintes:
- O sistema só percebe a expiração quando ela já aconteceu (não há como consultar a validade do token pela API).
- O plantão não tinha acesso ao portal (15 dos 42 minutos foram procurando quem tinha).

## O que funcionou

- Alarme específico (`upstream-unauthorized`) com mensagem "TOKEN EXPIRADO" e link direto para o runbook: diagnóstico em 3 minutos.
- A releitura do segredo após 401 fez a recuperação acontecer **sem deploy** e em segundos após a gravação.
- `/health` independente do parceiro: nenhuma task reciclada, nenhum efeito cascata.
- O token nunca apareceu em log, chat ou ticket durante o incidente.

## O que não funcionou

- Detecção só depois do impacto; nenhum aviso preventivo.
- Dependência de uma pessoa para acessar o portal do parceiro.
- O e-mail do alarme demorou 7 minutos para ser reconhecido.

## Ações

| Ação | Tipo | Responsável (papel) | Prazo (fictício) |
|---|---|---|---|
| Registrar a data de expiração como tag do segredo (`expires-at`) ao gravar, e criar um alarme/evento agendado (EventBridge Scheduler) que avisa 2 dias antes | prevenção | dono do serviço | 2026-12-05 |
| Dar acesso ao portal do parceiro a pelo menos dois membros do plantão, com MFA | mitigação | líder do time | 2026-11-27 |
| Integrar o SNS dos alarmes com o canal de plantão (além de e-mail) | detecção | dono do serviço | 2026-12-05 |
| Perguntar ao parceiro sobre credenciais de longa duração ou OAuth client credentials, que permitiriam rotação automática | causa raiz | dono do serviço | 2026-12-15 |
| Treinar o cenário 1 do runbook com o plantão (game day) | preparo | líder do time | 2026-12-15 |
