## Context

Referência: `eks-terraform` (`terraform-deploy.yml`, `terraform-plan.yml`, `_terraform-validate.yml`, `_security-scan.yml`, `lint.yml`) e a action `gulinux86/ci-templates/.github/actions/aws-terraform-setup`. Aqui não há camadas `foundation` e `workload`: as raízes são `infra/envs/dev` e `infra/envs/prod`, e há uma aplicação com imagem própria.

## Goals / Non-Goals

**Goals:** mesmo formato de gates, autenticação, environment, concorrência e plan salvo do `eks-terraform`; manter smoke test e rollback deste projeto.

**Non-Goals:** workflow de destroy e de upgrade (o `eks-terraform` tem; aqui a destruição segue manual, `docs/ARCHITECTURE.md`); uma role por ambiente.

## Decisions

1. **Um job `deploy` só, com build dentro.** Separar build e deploy exigiria dois jobs com `environment:` (a role de deploy só confia nesse claim), e o `prod` pediria duas aprovações. Build e push acontecem depois da aprovação, no mesmo job.
2. **Build só quando a imagem não existe.** Com `image_tag` informado, o deploy reaproveita a imagem; é como o `prod` recebe a mesma imagem testada no `dev`.
3. **ECR criado no primeiro deploy** com `plan -target=module.ecr -out` e apply do plan salvo, eliminando o passo manual de `-target`.
4. **Plan com a imagem em execução.** O `terraform-plan` lê a tag da task definition atual, para que o PR mostre só a diferença de infraestrutura.
5. **Secrets para ARNs e bucket.** O repositório é público; o nome do bucket inclui o ID da conta. Os ARNs seguem o `eks-terraform`, que também os guarda como secrets.
6. **Uma role de deploy para os dois ambientes**, confiando em `environment:dev` e `environment:prod`. A separação por conta fica em `docs/open-questions.md`.
7. **Política de deploy em duas managed policies** (`compute`: state, ECR, ECS, ELB, EC2; `support`: IAM, logs, alarmes, SNS, segredos, KMS, auto scaling, S3 de logs e WAF), porque uma só passa de 6.144 caracteres.

## Risks / Trade-offs

- Rollback pelo workflow deixa o state apontando para a revisão nova; o próximo deploy reconcilia (igual a antes).
- Os logs públicos do Actions mostram ARNs com o ID da conta nas saídas do `terraform plan`. O ID não é credencial; os arquivos do repositório não o contêm.
