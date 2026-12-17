## 1. Serviço

- [x] 1.1 `ApiKeyProperties`, `ApiKeySource`, `ApiKeyFilter` (tempo constante, 401 sem detalhes, `/health` livre) e cliente do Secrets Manager `@Lazy`. Verificação: `cd service && mvn -B test -Dtest=ApiKeyFilterTest,ApiKeyIntegrationTest,TokenSourceGuardTest`
- [x] 1.2 Suíte completa e metric filters. Verificação: `mvn -B verify && python3 ../scripts/check_metric_filters.py`

## 2. Infraestrutura

- [x] 2.1 Segredo da API key, leitura pela task role e variáveis da task. Verificação: `terraform -chdir=infra/envs/dev validate`
- [x] 2.2 Módulo `waf` e `enable_waf` por ambiente. Verificação: `terraform -chdir=infra/modules/waf validate && terraform -chdir=infra/envs/prod validate`
- [x] 2.3 Entrega de logs do WAF na política de deploy. Verificação: `terraform -chdir=infra/bootstrap validate`
- [x] 2.4 Lint e scans. Verificação: `tflint --recursive && checkov -d infra --framework terraform && trivy config --ignorefile .trivyignore.yaml .`

## 3. Documentação

- [x] 3.1 Endurecimento e modelo de ameaças em `docs/ARCHITECTURE.md`; ADRs 016, 017, 018; cadastro da API key em `docs/token-rotation.md`. Verificação: `grep -c "Modelo de ameaças" docs/ARCHITECTURE.md`
