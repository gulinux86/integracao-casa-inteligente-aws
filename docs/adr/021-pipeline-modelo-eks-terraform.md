# ADR 021: Pipeline no modelo do `eks-terraform`: deploy manual por ambiente

- Status: aceito
- Data: 2026-12-17
- Substitui parte do ADR 012 (gatilho e aprovação do deploy)

## Contexto

O deploy original rodava em todo push na `main`, com a variável `APPLY_ENABLED` como chave e um environment `production` entre plan e apply. Os outros repositórios de plataforma do autor (`eks-terraform`) usam outro modelo, e manter dois modelos significa duas formas de operar e de revisar.

## Decisão

Seguir o modelo do `eks-terraform`:

- `terraform-deploy.yml` só por `workflow_dispatch`, escolhendo `dev` ou `prod`. Nada aplica no merge.
- Gates sem credencial antes de qualquer role: `ci.yml`, `_terraform-validate.yml` e `_security-scan.yml`, os mesmos workflows chamados em pull requests.
- Um único job com `environment: <ambiente>`, concorrência por ambiente sem cancelamento, autenticação pela action compartilhada `ci-templates/aws-terraform-setup`, `plan -out` e apply do plan salvo.
- A role de deploy confia só em `environment:dev` e `environment:prod`. Os dois environments aceitam só a `main`; o `prod` exige revisor.
- `terraform-plan.yml` com a role somente leitura, sem environment, e `-lock=false`.

Diferenças por causa da aplicação: o job de deploy também cria o ECR no primeiro deploy, faz build e push quando a imagem não existe, e mantém smoke test e rollback. Build e deploy ficam no mesmo job porque separar exigiria dois jobs com environment e duas aprovações no prod.

## Consequências

- Mais um clique para cada deploy, em troca de nenhum apply acidental e do mesmo fluxo nos repositórios.
- Promover ao prod é reutilizar o SHA do dev em `image_tag`: a mesma imagem testada.
- Aprovação de environment e política de branch exigem repositório público (ou plano pago); por isso o repositório é público e o ID da conta fica só em secrets.
