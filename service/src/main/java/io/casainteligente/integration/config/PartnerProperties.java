package io.casainteligente.integration.config;

import java.net.URI;
import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Partner API settings. Header name, scheme and HTTP method are configuration because the
 * partner contract is not confirmed (docs/open-questions.md).
 */
@ConfigurationProperties(prefix = "partner")
public record PartnerProperties(
        URI url,
        String method,
        String authHeader,
        String authScheme,
        Duration connectTimeout,
        Duration readTimeout,
        Duration retryAfter) {

    public PartnerProperties {
        if (url == null) {
            throw new IllegalArgumentException("partner.url is required");
        }
        method = method == null || method.isBlank() ? "GET" : method.trim().toUpperCase();
        authHeader = authHeader == null || authHeader.isBlank() ? "Authorization" : authHeader.trim();
        authScheme = authScheme == null ? "" : authScheme.trim();
        connectTimeout = connectTimeout == null ? Duration.ofSeconds(2) : connectTimeout;
        readTimeout = readTimeout == null ? Duration.ofSeconds(5) : readTimeout;
        retryAfter = retryAfter == null ? Duration.ofSeconds(30) : retryAfter;
    }

    /** Retries are only safe for idempotent methods (RFC 9110, section 9.2.2). */
    public boolean idempotent() {
        return switch (method) {
            case "GET", "HEAD", "OPTIONS", "PUT", "DELETE" -> true;
            default -> false;
        };
    }

    public String authorizationValue(String token) {
        return authScheme.isEmpty() ? token : authScheme + " " + token;
    }
}
