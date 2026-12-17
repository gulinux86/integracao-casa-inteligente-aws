# ADR 007: Permissions boundary nas roles criadas pelo pipeline

- Status: aceito
- Data: 2026-12-17

## Contexto

A role de deploy precisa criar roles IAM (execution role, task role, role dos flow logs). Quem pode criar roles e anexar políticas pode, em tese, criar uma role administradora e passá-la a uma task: escalada de privilégio.

## Decisão

O bootstrap cria a política `casa-inteligente-workload-boundary` (logs do projeto, pull do ECR do projeto, leitura dos segredos do projeto, `kms:Decrypt` via Secrets Manager, X-Ray). A role de deploy só pode chamar `iam:CreateRole` e `iam:PutRolePolicy` com a condição `iam:PermissionsBoundary` igual a esse ARN, só em roles com prefixo `casa-inteligente-<env>-`, e não tem `iam:AttachRolePolicy` nem `iam:DeleteRolePermissionsBoundary`. `iam:PassRole` só para `ecs-tasks` e `vpc-flow-logs`.

## Alternativas consideradas

- **Confiar só no prefixo de nome**: não impede uma política inline `Action: "*"`. Rejeitada.
- **Roles criadas no bootstrap e só referenciadas pelos ambientes**: seguro, mas tira do pipeline qualquer mudança de permissão da aplicação. Rejeitada.
- **SCP em AWS Organizations**: o controle certo em multi-conta, mas a conta do case pode não estar numa organização. Registrada como evolução.

## Consequências

- Uma permissão nova da aplicação exige mudar o boundary (PR no bootstrap, aplicado por um humano) e a política da task.
