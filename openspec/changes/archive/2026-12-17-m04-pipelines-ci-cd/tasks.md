## 1. Workflows

- [x] 1.1 `ci.yml` (Maven, JaCoCo, hadolint, gitleaks, trivy fs, trivy image com SARIF). Verificação: `actionlint .github/workflows/ci.yml`
- [x] 1.2 `infra-plan.yml` (estático, plan com OIDC, comentário único, artefato, Infracost opcional). Verificação: `actionlint .github/workflows/infra-plan.yml`
- [x] 1.3 `deploy.yml` (CI reutilizado, push com digest, plan, aprovação, apply do plan salvo, smoke test, rollback, `APPLY_ENABLED`, concorrência). Verificação: `actionlint .github/workflows/deploy.yml`

## 2. Governança

- [x] 2.1 `CODEOWNERS`, template de PR, Dependabot. Verificação: `ls .github/CODEOWNERS .github/pull_request_template.md .github/dependabot.yml`
- [x] 2.2 Todas as actions de terceiros por SHA. Verificação: `! grep -E "uses: [^.].*@v[0-9]" .github/workflows/*.yml`
- [x] 2.3 Só segredos e variáveis documentados. Verificação: `grep -rhoE "(secrets|vars)\.[A-Z_]+" .github/workflows | sort -u`

## 3. Documentação

- [x] 3.1 Seção de CI/CD, tabela de variáveis, checklist do GitHub e lista de evidências em `docs/ARCHITECTURE.md`; ADRs 012 e 013. Verificação: `grep -c "Checklist de configuração do GitHub" docs/ARCHITECTURE.md`
