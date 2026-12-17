# syntax=docker/dockerfile:1.7
# Imagens base fixadas por digest; o Dependabot (ecosystem docker) propõe atualizações.

# ---------- build ----------
FROM maven:3.9-eclipse-temurin-21@sha256:99e61abcff91a9b1333463bd8451fb18495d6eba9250ac66a338b518f8278320 AS build
WORKDIR /build
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 mvn -B -q dependency:go-offline
COPY src ./src
# Os testes rodam no CI (mvn verify) antes do build da imagem; aqui só empacota.
RUN --mount=type=cache,target=/root/.m2 mvn -B -q package -DskipTests \
 && java -Djarmode=tools -jar target/app.jar extract --layers --destination target/extracted

# ---------- runtime ----------
# Distroless: só a JRE, sem shell nem gerenciador de pacotes. Usuário nonroot = 65532.
FROM gcr.io/distroless/java21-debian13:nonroot@sha256:249e69f52732caa6fe4d316fbad209a624ca9652f9c3f61a0dfc91105bdee0e3
ARG GIT_SHA=unknown
LABEL org.opencontainers.image.title="casa-inteligente-integration-service" \
      org.opencontainers.image.revision="${GIT_SHA}" \
      org.opencontainers.image.source="https://github.com/gulinux86/integracao-casa-inteligente-aws"
WORKDIR /app
# Camadas da menos para a mais volátil: dependências mudam pouco, o código muda a cada commit.
# Arquivos ficam com dono root e só leitura para o usuário da aplicação.
COPY --from=build /build/target/extracted/dependencies/ ./
COPY --from=build /build/target/extracted/snapshot-dependencies/ ./
COPY --from=build /build/target/extracted/application/ ./
USER 65532:65532
EXPOSE 8080
# Funciona com sistema de arquivos raiz somente leitura: só /tmp precisa ser gravável.
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-XX:+ExitOnOutOfMemoryError", "-Djava.io.tmpdir=/tmp", "-Djava.security.egd=file:/dev/./urandom", "-jar", "/app/app.jar"]
