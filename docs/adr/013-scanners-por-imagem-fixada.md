# ADR 013: Scanners no CI por imagem de contêiner fixada por digest

- Status: aceito
- Data: 2026-12-17

## Contexto

Trivy, gitleaks e checkov têm actions oficiais no GitHub. Actions de terceiros executam código com o token do job e já foram alvo de ataques de cadeia de suprimentos (tags reescritas para apontar para código malicioso).

## Decisão

- Actions de terceiros só onde não há alternativa simples (checkout, setup-java, credenciais AWS, buildx, upload de SARIF, setup-terraform, setup-tflint, hadolint, Infracost), todas fixadas por SHA de commit com a versão em comentário, atualizadas pelo Dependabot.
- Trivy, gitleaks e checkov rodam como **imagens Docker fixadas por digest** (`aquasec/trivy:0.70.0@sha256:...`, `zricethezav/gitleaks:v8.30.1@sha256:...`, `bridgecrew/checkov:3.4.15@sha256:...`), as mesmas versões usadas localmente pelo `Makefile`.
- `persist-credentials: false` em todo checkout.

## Alternativas consideradas

- **`aquasecurity/trivy-action`, `gitleaks/gitleaks-action`, `bridgecrewio/checkov-action`**: mais um nível de código de terceiros (a action baixa o binário); a do gitleaks exige licença para organizações. Rejeitadas.

## Consequências

- Atualizar um scanner é trocar o digest (o Dependabot não acompanha imagens referenciadas dentro de `run:`; revisão mensal manual registrada no runbook de manutenção).
