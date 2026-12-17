# ADR 002: ECS Fargate em vez de EKS

- Status: aceito
- Data: 2026-12-17

## Contexto

Um único serviço HTTP sem estado, atrás de um ALB, com deploy por pipeline. O case avalia IaC, segurança, CI/CD e observabilidade, não a operação de um cluster.

## Decisão

ECS com Fargate, um cluster por ambiente, um service com autoscaling.

## Alternativas consideradas

- **EKS (com nós gerenciados ou Karpenter)**: acrescenta a taxa do control plane por cluster, upgrades de versão do Kubernetes, AWS Load Balancer Controller, Pod Identity ou IRSA, add-ons e políticas de rede. Nenhum desses itens é avaliado no case, e todos aumentam custo e superfície de ataque. Rejeitado.
- **ECS no EC2**: mais barato em carga constante, mas exige gerenciar AMIs, patches e capacidade. Rejeitado pelo trabalho operacional.
- **App Runner**: o mais simples, mas com menos controle de rede (subnets privadas, security groups), de deploy e de observabilidade, que são justamente os eixos avaliados. Rejeitado.
- **Lambda + API Gateway**: barato em baixo volume, mas cold start de JVM e um modelo de execução diferente do pedido (contêiner). Rejeitado.

## Quando o EKS faria sentido

- Vários serviços (dezenas) e um time de plataforma dedicado a manter o cluster.
- Necessidade do ecossistema Kubernetes: Argo CD/GitOps, service mesh, operadores (bancos, Kafka), políticas com OPA/Kyverno.
- Portabilidade real entre nuvens ou on-premises com o mesmo modelo de deploy.
- Cargas que se beneficiam de bin-packing em nós próprios (custo em escala).

Nesses casos, a migração reaproveita a imagem, o pipeline e a observabilidade; muda a camada `ecs-service` para manifests ou Helm.

## Consequências

- Sem custo de control plane; paga-se só vCPU e memória das tasks.
- Deploy rolling nativo com circuit breaker e rollback automático.
- Menos portabilidade, aceita conscientemente.
