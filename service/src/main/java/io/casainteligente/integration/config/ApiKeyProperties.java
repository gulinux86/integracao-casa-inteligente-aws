package io.casainteligente.integration.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/** Client authentication for /dispositivos with an API key stored in Secrets Manager. */
@ConfigurationProperties(prefix = "api-key")
public record ApiKeyProperties(Boolean required, String secretId, Duration cacheTtl, String header) {

    public ApiKeyProperties {
        required = required == null || required;
        cacheTtl = cacheTtl == null ? Duration.ofSeconds(300) : cacheTtl;
        header = header == null || header.isBlank() ? "X-API-Key" : header;
    }
}
