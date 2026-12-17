# ADR 014: Tracing com OpenTelemetry e X-Ray não implementado agora

- Status: aceito
- Data: 2026-12-17

## Contexto

Tracing (ADOT como sidecar + agente OpenTelemetry Java exportando para o X-Ray) é item de Nível 3. A requisição tem um único salto a jusante: serviço → parceiro.

## Decisão

Não implementar nesta entrega. A correlação fica com:

- `requestId` (gerado ou recebido em `X-Request-Id`) em toda linha de log;
- `traceId` extraído de `X-Amzn-Trace-Id`, o cabeçalho que o ALB injeta, que liga o log da aplicação ao access log do ALB;
- `upstreamLatencyMs` e `durationMs` por requisição, que já separam tempo do parceiro e tempo total.

## Alternativas consideradas

- **ADOT sidecar + agente Java**: o sidecar pede reserva de CPU e memória em cada task (por exemplo 256 unidades de CPU e 512 MiB; perto de dobrar o custo de Fargate de uma task de 0,5 vCPU), o agente aumenta o tempo de inicialização da JVM, e há custo por trace gravado e consultado no X-Ray. Para um único salto, o ganho sobre os campos de log é pequeno. Adiado.
- **Micrometer Tracing com exportador OTLP direto, sem sidecar**: menos peças, mas ainda exige um coletor para o X-Ray. Adiado.

## Próximo passo (quando houver mais de um serviço ou dependência)

1. Container `aws-otel-collector` na task definition, com config para receber OTLP e exportar para o X-Ray.
2. Agente OpenTelemetry Java via `JAVA_TOOL_OPTIONS=-javaagent:...` na imagem; propagação W3C e X-Ray.
3. Permissões `xray:PutTraceSegments`, `xray:PutTelemetryRecords`, `xray:GetSamplingRules`, `xray:GetSamplingTargets` na task role. O permissions boundary do bootstrap já as permite (ADR 007).
4. Amostragem de 5% e 100% dos erros para controlar o custo.
