# ADR 019: Ambientes `dev` e `prod` como raízes separadas; só o dev é aplicado

- Status: aceito; layout atualizado pelo [ADR 023](023-camadas-foundation-e-workload.md)
- Data: 2026-12-17

## Contexto

Separação de ambientes pontua no case, mas dois ambientes aplicados dobram o custo (~US$ 92 + ~US$ 162 por mês em `us-east-1`, estimativa em `docs/custo-finops.md`).

## Decisão

`infra/envs/dev` e `infra/envs/prod` com os mesmos arquivos, os mesmos módulos e `terraform.tfvars` diferentes (dev: 1 NAT, 1–2 tasks, 14 dias de logs, sem WAF, ECR e segredos descartáveis; prod: NAT por AZ, 2–6 tasks, 30 dias, WAF, access logs, deletion protection). State separado por chave (`dev/` e `prod/`) no mesmo bucket. O `terraform-deploy.yml` aplica o ambiente escolhido no disparo; o prod exige aprovação e é validado (`validate`, `tflint`, `checkov`) em todo PR e em todo deploy (ADR 021).

## Alternativas consideradas

- **Workspaces**: um diretório, estados separados, mas o mesmo código e variáveis por padrão facilitam aplicar no ambiente errado e escondem as diferenças. Rejeitada (ver ADR 004).
- **Terragrunt**: tira a duplicação dos arquivos de raiz, mas adiciona uma ferramenta para explicar. Rejeitada para dois ambientes.
- **Contas AWS separadas por ambiente**: o certo em produção real (isolamento de blast radius e de permissões). Fora do alcance de uma conta de teste; registrado como evolução.

## Consequências

- `main.tf`, `variables.tf` e `outputs.tf` são iguais nas duas raízes; mudar um exige mudar o outro (o `validate` do prod no CI pega divergências de variáveis).
- Promover ao prod é disparar o `terraform-deploy.yml` com `environment: prod` e o mesmo `image_tag` do dev; o environment `prod` exige aprovação.
