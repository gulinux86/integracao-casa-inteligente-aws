# ADR 008: Rede em duas AZs e NAT por variável

- Status: aceito
- Data: 2026-12-17

## Contexto

As tasks ficam em subnets privadas e precisam de saída para a API do parceiro e para as APIs da AWS. NAT gateway é cobrado por hora e por GB processado.

## Decisão

VPC em 2 AZs, subnets públicas (ALB, NAT) e privadas (tasks), endpoint de gateway do S3 (grátis) e `nat_gateway_count`: **1 no dev**, **um por AZ no prod**. Flow logs só de tráfego rejeitado por padrão.

## Alternativas consideradas

- **Tasks em subnet pública com IP público, sem NAT**: mais barato, mas expõe as tasks e contraria o case. Rejeitada.
- **Endpoints de interface para ECR, Secrets Manager e Logs, sem NAT**: a task ainda precisa sair para o parceiro na internet; seriam 4 endpoints × 2 AZs cobrados por hora além do NAT. Rejeitada para este tamanho (comparação em `docs/custo-finops.md`).
- **Um NAT também no prod**: a perda da AZ do NAT derruba a saída das duas AZs. Rejeitada para o prod.

## Consequências

- No dev, a saída para a internet depende de uma AZ.
- No prod, o NAT é o maior custo fixo de rede.
