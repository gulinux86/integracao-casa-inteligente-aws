# cost-finops Specification

## Purpose
Estimativa de custo mensal com fontes e datas e recomendações de FinOps.
## Requirements
### Requirement: Estimativa com fonte e data
`docs/custo-finops.md` DEVE (SHALL) estimar o custo mensal do dev e do prod por recurso, com fórmula, premissas, fonte e data de cada preço, todos marcados como estimativa, com o total na região padrão `us-east-1` e a comparação com `sa-east-1`.

#### Scenario: Conferência de um número
- **WHEN** o avaliador quer conferir o custo do NAT
- **THEN** encontra o preço unitário, a fonte, a data e a fórmula usada

### Requirement: Recomendações de FinOps
O documento DEVE (SHALL) recomendar NAT único fora do prod, escala ou destruição do dev fora de uso, retenção de logs, lifecycle do ECR, Graviton/ARM64 quando disponível na região, Savings Plans e a comparação entre endpoints de interface e NAT.

#### Scenario: Maior custo do dev
- **WHEN** alguém pergunta onde está o dinheiro no dev
- **THEN** o documento mostra que NAT, ALB e IPv4 somam a maior parte

