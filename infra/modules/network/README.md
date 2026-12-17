# Módulo `network`

VPC em 2 ou 3 AZs com subnets públicas (ALB, NAT) e privadas (tasks), internet gateway, NAT gateways conforme `nat_gateway_count` (1 no dev, um por AZ no prod), endpoint de gateway do S3 nas route tables privadas, security group padrão fechado e VPC flow logs no CloudWatch com retenção definida.

| Entrada | Descrição |
|---|---|
| `name_prefix`, `log_group_prefix` | Nomes dos recursos e do log group |
| `vpc_cidr`, `az_count` | Endereçamento: públicas em `/24` a partir do índice 0, privadas a partir do 10 |
| `nat_gateway_count` | Custo x HA de saída |
| `flow_logs_retention_days`, `flow_logs_traffic_type` | Retenção e volume dos flow logs (`REJECT` por padrão) |
| `permissions_boundary_arn` | Boundary da role dos flow logs |

Saídas: `vpc_id`, `vpc_cidr`, `public_subnet_ids`, `private_subnet_ids`, `nat_gateway_count`.
