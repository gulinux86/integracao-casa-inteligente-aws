# Stubs do WireMock

Usados pelo `docker-compose.yml` para desenvolvimento local e para testes de falha. Os testes automatizados (`PartnerIntegrationTest`) declaram os mesmos cenários em código.

| Cenário | Caminho | Resposta |
|---|---|---|
| ok (padrão) | `/produtos/listar-dispositivos/v1` | 200 com corpo fictício |
| vazio | `/cenarios/vazio/produtos/listar-dispositivos/v1` | 200 `[]` |
| 401 | `/cenarios/401/produtos/listar-dispositivos/v1` | 401 |
| 500 | `/cenarios/500/produtos/listar-dispositivos/v1` | 500 |
| lento | `/cenarios/lento/produtos/listar-dispositivos/v1` | 200 depois de 8 s (maior que o read timeout de 5 s) |

Para trocar de cenário, suba o serviço com `UPSTREAM_PATH`, por exemplo `UPSTREAM_PATH=/cenarios/500/produtos/listar-dispositivos/v1 docker compose up -d`.

Os corpos são fictícios, no mesmo envelope da resposta real confirmada em 2026-12-18 (`{"status", "data"}`, ver `docs/open-questions.md`); o serviço devolve o JSON do parceiro sem modelar campos. Testes de carga, retry e timeout usam só estes stubs, nunca a API real.
