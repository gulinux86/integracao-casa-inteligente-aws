## O que muda

<!-- Uma ou duas frases. Qual mudança do OpenSpec (openspec/changes/...) ou issue? -->

## Como foi verificado

<!-- Comandos e resultados: mvn verify, terraform validate, plan do PR, curl local... -->

## Checklist de segurança

- [ ] Nenhum token, senha, chave AWS ou dado de conta em código, tfvars, testes, docs ou logs
- [ ] Permissões IAM novas são mínimas, com recurso específico (sem `*` sem justificativa)
- [ ] Nenhuma regra de security group abre portas novas para `0.0.0.0/0`
- [ ] Actions novas fixadas por SHA de commit e com `permissions:` mínimas
- [ ] Achados novos do checkov/trivy corrigidos ou justificados em `docs/checkov-findings.md`

## Checklist de custo

- [ ] O comentário do `terraform plan` foi lido; recursos pagos novos estão no `design.md` com a variável que os desliga
- [ ] Diferença do Infracost (quando configurado) é esperada
- [ ] `docs/custo-finops.md` atualizado se o custo mensal mudou

## Rollback

<!-- Como desfazer: reverter o commit, voltar a task definition, terraform apply da versão anterior... -->
