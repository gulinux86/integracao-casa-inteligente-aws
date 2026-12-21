# Módulo `ecs-cluster`

Cluster ECS do ambiente, na camada `foundation`. Os services ficam na camada `workload` (módulo `ecs-service`) e recebem o ARN e o nome do cluster pelo state do foundation.

- **Container Insights**: ligado por `container_insights` (padrão `true`).

Entradas: `name_prefix`, `container_insights`.

Saídas: `cluster_name`, `cluster_arn`.
