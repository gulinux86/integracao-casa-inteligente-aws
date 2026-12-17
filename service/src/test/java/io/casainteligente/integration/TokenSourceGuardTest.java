package io.casainteligente.integration;

import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.boot.SpringApplication;

class TokenSourceGuardTest {

    @Test
    void envTokenSourceOutsideLocalProfileFailsStartup() {
        SpringApplication app = new SpringApplication(IntegrationApplication.class);
        assertThatThrownBy(() -> app.run("--token.source=env", "--server.port=0", "--spring.profiles.active=prod", "--api-key.required=false"))
                .hasStackTraceContaining("only allowed with the 'local' profile");
    }

    @Test
    void requiredApiKeyWithoutSecretIdFailsStartup() {
        SpringApplication app = new SpringApplication(IntegrationApplication.class);
        assertThatThrownBy(() -> app.run("--token.source=aws", "--token.secret-id=x", "--server.port=0",
                "--api-key.required=true", "--api-key.secret-id="))
                .hasStackTraceContaining("API_KEY_SECRET_ID is required");
    }

    @Test
    void awsSourceWithoutSecretIdFailsStartup() {
        SpringApplication app = new SpringApplication(IntegrationApplication.class);
        assertThatThrownBy(() -> app.run("--token.source=aws", "--token.secret-id=", "--server.port=0", "--api-key.required=false"))
                .hasStackTraceContaining("TOKEN_SECRET_ID is required");
    }
}
