# Estado do ambiente dev na AWS (2026-12-18)

Coletado com o AWS CLI logo depois do smoke test. O ID da conta foi substituído por `<ID_DA_CONTA>`.

## ECS: service estável, circuit breaker com rollback

```json
{
  "status": "ACTIVE",
  "desiredCount": 1,
  "runningCount": 1,
  "launchType": "FARGATE",
  "taskDefinition": "arn:aws:ecs:us-east-1:<ID_DA_CONTA>:task-definition/casa-inteligente-dev-service:7",
  "deployments": [
    {
      "status": "PRIMARY",
      "rolloutState": "COMPLETED",
      "taskDefinition": "arn:aws:ecs:us-east-1:<ID_DA_CONTA>:task-definition/casa-inteligente-dev-service:7",
      "running": 1
    }
  ],
  "circuitBreaker": {
    "enable": true,
    "rollback": true
  }
}
```

## Task definition em execução

Root filesystem somente leitura, usuário não-root, sem modo privilegiado, `/tmp` como volume. O token e a API key **não** aparecem em `environment`: só o nome do segredo (`TOKEN_SECRET_ID`) e a referência em `secrets`.

```json
{
  "family": "casa-inteligente-dev-service",
  "revision": 7,
  "cpu": "512",
  "memory": "1024",
  "runtimePlatform": {
    "cpuArchitecture": "X86_64",
    "operatingSystemFamily": "LINUX"
  },
  "image": "<ID_DA_CONTA>.dkr.ecr.us-east-1.amazonaws.com/casa-inteligente-dev-service:c66773c72e6cb57ed59e284a56bace9ab19c4ca5",
  "readonlyRootFilesystem": true,
  "user": "65532:65532",
  "privileged": false,
  "mountPoints": [
    {
      "sourceVolume": "tmp",
      "containerPath": "/tmp",
      "readOnly": false
    }
  ],
  "environment": [
    {
      "name": "UPSTREAM_URL",
      "value": "https://api-casainteligente.intelbras.com.br/produtos/listar-dispositivos/v1"
    },
    {
      "name": "AWS_REGION",
      "value": "us-east-1"
    },
    {
      "name": "TOKEN_SECRET_ID",
      "value": "arn:aws:secretsmanager:us-east-1:<ID_DA_CONTA>:secret:casa-inteligente-dev-partner-token-Lbul9a"
    },
    {
      "name": "API_KEY_SECRET_ID",
      "value": "arn:aws:secretsmanager:us-east-1:<ID_DA_CONTA>:secret:casa-inteligente-dev-api-key-XbrzGc"
    },
    {
      "name": "SPRING_PROFILES_ACTIVE",
      "value": "dev"
    },
    {
      "name": "API_KEY_REQUIRED",
      "value": "true"
    },
    {
      "name": "UPSTREAM_AUTH_HEADER",
      "value": "Authorization"
    },
    {
      "name": "UPSTREAM_METHOD",
      "value": "POST"
    },
    {
      "name": "UPSTREAM_AUTH_SCHEME",
      "value": "Bearer"
    }
  ],
  "secrets": null
}
```

## ALB e target group

```json
{
  "esquema": "internet-facing",
  "estado": "active",
  "azs": [
    "us-east-1a",
    "us-east-1b"
  ]
}
```

```json
[
  {
    "alvo": "10.20.10.88",
    "porta": 8080,
    "estado": "healthy",
    "az": "us-east-1a"
  }
]
```

O dev roda com 1 task (`desired_count` do dev); o ALB está em 2 AZs. No `prod`, o service usa 2 tasks em 2 AZs com autoscaling (ADR 010).

O WAF fica desligado no dev por custo (`enable_waf = false` em `infra/envs/dev/terraform.tfvars`) e ligado no prod; por isso a consulta do Web ACL do ALB do dev volta vazia.

## Segredos (metadados, sem valores)

```json
{
    "nome": "casa-inteligente-dev-partner-token",
    "kms": null,
    "ultimaAlteracao": "2026-12-18T10:39:18.886000-03:00",
    "ultimoAcesso": "2026-12-17T21:00:00-03:00",
    "versoes": {
        "211aa87c-d39b-4335-82ef-9af6a3c6bfc3": [
            "AWSCURRENT"
        ],
        "400a79af-017e-4eb3-8a76-ff3aaed3a592": [
            "AWSPREVIOUS"
        ]
    }
}
{
    "nome": "casa-inteligente-dev-api-key",
    "kms": null,
    "ultimaAlteracao": "2026-12-18T10:16:29.195000-03:00",
    "ultimoAcesso": "2026-12-17T21:00:00-03:00",
    "versoes": {
        "139ea9ae-3ac3-446b-8aa2-6ace5c230f4a": [
            "AWSCURRENT"
        ]
    }
}
```

## Alarmes e dashboard

```json
{
  "metricos": [
    {
      "nome": "casa-inteligente-dev-alb-5xx-rate",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-circuit-open",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-latency-p95",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-secret-access-failure",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-slo-burn-fast-long",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-slo-burn-fast-short",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-slo-burn-slow-long",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-slo-burn-slow-short",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-tasks-below-desired",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-unhealthy-hosts",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-upstream-unauthorized",
      "estado": "OK"
    }
  ],
  "compostos": [
    {
      "nome": "casa-inteligente-dev-slo-burn-fast",
      "estado": "OK"
    },
    {
      "nome": "casa-inteligente-dev-slo-burn-slow",
      "estado": "OK"
    }
  ]
}
```

Dashboard: `casa-inteligente-dev-slis`.
