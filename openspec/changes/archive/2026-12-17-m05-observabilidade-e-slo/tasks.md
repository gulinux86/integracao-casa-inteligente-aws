## 1. Módulo de observabilidade

- [x] 1.1 `metric-filters.json` e metric filters. Verificação: `terraform -chdir=infra/modules/observability init -backend=false && terraform -chdir=infra/modules/observability validate`
- [x] 1.2 SNS e alarmes com runbook, períodos e `treat_missing_data`. Verificação: `terraform -chdir=infra/modules/observability validate`
- [x] 1.3 Burn rate (4 alarmes + 2 compostos). Verificação: `grep -c aws_cloudwatch_composite_alarm infra/modules/observability/alarms.tf`
- [x] 1.4 Dashboard de SLIs. Verificação: `terraform -chdir=infra/modules/observability validate`
- [x] 1.5 Ligar o módulo em dev e prod. Verificação: `for e in dev prod; do terraform -chdir=infra/envs/$e validate; done && checkov -d infra --framework terraform`

## 2. Teste dos padrões

- [x] 2.1 Surefire grava a saída dos testes; script de verificação; passo no CI e no `make test`. Verificação: `cd service && mvn -B verify && cd .. && python3 scripts/check_metric_filters.py`

## 3. Documentação

- [x] 3.1 `docs/slo.md`, ADRs 014 e 015. Verificação: `grep -c "216 minutos" docs/slo.md`
