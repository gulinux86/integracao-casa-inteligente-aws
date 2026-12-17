## Context

As imagens distroless sem Java (`cc-debian13`, `base-debian13`) têm 0 HIGH/CRITICAL; as 9 CVEs vêm só da camada Java (trivy 0.70.0 em modo remoto, 2026-12-17).

## Decisions

1. **`jlink` sobre `cc-debian13`** em vez de `base-debian13`: a JVM precisa de `libstdc++6`, `libgcc-s1` e `zlib1g`, que estão na `cc`.
2. **Lista fixa de módulos** no Dockerfile, comentada, em vez de `jdeps` no build: `jdeps` sobre o jar do Spring Boot é lento e frágil com jars multi-release. O teste de inicialização do CI cobre o risco de módulo faltando.
3. **JRE em estágio próprio** (`eclipse-temurin:21-jdk-noble` por digest): a versão do Java de produção não depende da imagem do Maven, que o Dependabot pode atualizar para outro JDK.
4. **Gate em HIGH**: com a base limpa, uma HIGH nova vira decisão explícita.

## Risks / Trade-offs

- Dependência nova que precise de outro módulo do JDK quebra o teste de inicialização até o módulo ser acrescentado.
