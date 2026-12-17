# ADR 016: API key validada na aplicação

- Status: aceito
- Data: 2026-12-17

## Contexto

`/dispositivos` é público (ALB na internet) e devolve dados da conta do parceiro. O RT08 pede autenticação do endpoint público, além do WAF.

## Decisão

- Um segundo segredo, `casa-inteligente-<env>-api-key`, criado pelo Terraform **sem valor** e cadastrado à mão (como o token).
- A aplicação lê a chave em runtime (cache de 300 s) e exige o cabeçalho `X-API-Key` em `/dispositivos`, nunca em `/health` (o ALB chama sem chave).
- Comparação em tempo constante: SHA-256 dos dois valores comparados com `MessageDigest.isEqual`, de modo que o tempo não depende de quantos caracteres batem nem do tamanho do valor enviado.
- Falha → `401` com corpo de problema fixo, sem dizer se a chave faltou ou estava errada; o log registra só `event=client_unauthorized` e `reason`, nunca o valor. O WAF redige `x-api-key` dos próprios logs.
- `API_KEY_REQUIRED=false` só faz sentido localmente (padrão do profile `local`); com `true` e sem `API_KEY_SECRET_ID` a aplicação não sobe.

## Por que na aplicação

É o menor passo que protege o endpoint sem mudar a arquitetura: o ALB não valida cabeçalhos contra um segredo, e colocar a chave em uma regra do ALB ou do WAF a deixaria em texto no Terraform e no state.

## Alternativas consideradas

- **API Gateway (REST) com usage plans e API keys**: dá cotas e throttling por cliente e chaves gerenciadas, mas adiciona um serviço na frente do ALB (VPC Link, custo por requisição, outro ponto de latência). Faria sentido com vários clientes externos e necessidade de cota por cliente. As API keys do API Gateway também não são um mecanismo de autenticação forte (a AWS recomenda combiná-las com IAM, Cognito ou autorizadores).
- **Cognito ou outro IdP com JWT (OAuth 2.0 client credentials)**: autenticação de verdade, tokens com expiração, escopos e revogação; o ALB valida o JWT nativamente com o listener HTTPS e a ação `authenticate-oidc`/validação de JWT, ou a aplicação valida com Spring Security Resource Server. Exige HTTPS (domínio), um IdP e clientes capazes de obter tokens. É a evolução recomendada.
- **mTLS no ALB**: forte para máquina a máquina, mas exige PKI de clientes e HTTPS. Rejeitada para o case.

## Consequências

- Uma chave compartilhada: trocar exige coordenar os clientes (procedimento em `docs/token-rotation.md`).
- Sem domínio, a chave trafega em HTTP entre cliente e ALB (ADR 009). Com `certificate_arn`, em HTTPS.
