# syntax=docker/dockerfile:1.7
# Imagens base fixadas por digest; o Dependabot (ecosystem docker) propõe atualizações.

# ---------- build ----------
FROM maven:3.10.2-eclipse-temurin-27@sha256:f290c21ed5f807f94c4d9cb4bfd7d73fa2be3b3905ee508130352935eea0e23f AS build
WORKDIR /build
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 mvn -B -q dependency:go-offline
COPY src ./src
# Os testes rodam no CI (mvn verify) antes do build da imagem; aqui só empacota.
RUN --mount=type=cache,target=/root/.m2 mvn -B -q package -DskipTests \
 && java -Djarmode=tools -jar target/app.jar extract --layers --destination target/extracted

# ---------- jre ----------
# Runtime Java mínimo, montado com jlink a partir do Temurin 21. Estágio próprio, com a
# versão do Java no nome da imagem: uma atualização da imagem do Maven (que pode trazer
# outro JDK) não muda o Java de produção. A imagem distroless java21 traz fontconfig, e
# com ela libexpat1 e libuuid1, que somavam 9 CVEs HIGH sem correção no Debian 13; um
# serviço headless não usa nenhum dos dois. Lista de módulos: java.desktop entra por
# java.beans (Spring); java.sql por conversores do Spring e do Jackson; java.management e
# jdk.management pelo Actuator e pelas métricas de contêiner; jdk.crypto.ec pelo TLS com
# curvas elípticas (AWS e parceiro). Módulo faltando aparece no teste de inicialização do
# CI (ci.yml, job "Imagem e scan").
FROM eclipse-temurin:21-jdk-noble@sha256:a14f6874e06bff96fbb3eba067a30fdb3581cf6ec59e1666b0e32b8635242138 AS jre
RUN jlink \
      --add-modules java.base,java.desktop,java.instrument,java.logging,java.management,java.naming,java.net.http,java.security.jgss,java.sql,java.xml,jdk.crypto.ec,jdk.management,jdk.unsupported,jdk.zipfs \
      --strip-debug --no-header-files --no-man-pages --compress=zip-6 \
      --output /jre

# ---------- runtime ----------
# Distroless cc: glibc, libstdc++, zlib e certificados; sem shell nem gerenciador de
# pacotes. A JRE vem do estágio jre. Usuário nonroot = 65532.
FROM gcr.io/distroless/cc-debian13:nonroot@sha256:147226966a55b5d45e282d5c504872f2b0abcc2ef2a3a7eba44f8e175f872bdd
ARG GIT_SHA=unknown
LABEL org.opencontainers.image.title="casa-inteligente-integration-service" \
      org.opencontainers.image.revision="${GIT_SHA}" \
      org.opencontainers.image.source="https://github.com/gulinux86/integracao-casa-inteligente-aws"
ENV JAVA_HOME=/opt/java \
    PATH=/opt/java/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
COPY --from=jre /jre /opt/java
WORKDIR /app
# Camadas da menos para a mais volátil: dependências mudam pouco, o código muda a cada commit.
# Arquivos ficam com dono root e só leitura para o usuário da aplicação.
COPY --from=build /build/target/extracted/dependencies/ ./
COPY --from=build /build/target/extracted/snapshot-dependencies/ ./
COPY --from=build /build/target/extracted/application/ ./
# No ECS a raiz é somente leitura e /tmp é um volume da task. O VOLUME faz o Fargate copiar
# para o volume as permissões do /tmp da imagem (1777); sem ele, o volume nasce root 0755 e
# o Tomcat não consegue criar /tmp/tomcat com o usuário 65532.
VOLUME ["/tmp"]
USER 65532:65532
EXPOSE 8080
# Funciona com sistema de arquivos raiz somente leitura: só /tmp precisa ser gravável.
ENTRYPOINT ["/opt/java/bin/java", "-XX:MaxRAMPercentage=75.0", "-XX:+ExitOnOutOfMemoryError", "-Djava.io.tmpdir=/tmp", "-Djava.security.egd=file:/dev/./urandom", "-jar", "/app/app.jar"]
