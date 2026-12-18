package io.casainteligente.integration.config;

import java.net.URI;
import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Partner API settings. Method, body and auth header follow the partner documentation
 * (docs/open-questions.md, items 3 to 5) and stay configurable in case the contract changes.
 *
 * @param body      JSON request body sent as-is with Content-Type application/json; blank sends no body
 * @param retryable whether failed calls may be retried; null derives it from the method. The listing
 *                  endpoint is a read-only query over POST, so the default configuration sets it to true
 */
@ConfigurationProperties(prefix = "partner")
public record PartnerProperties(
        URI url,
        String method,
        String authHeader,
        String authScheme,
        String body,
        Boolean retryable,
        Duration connectTimeout,
        Duration readTimeout,
        Duration retryAfter) {

    public PartnerProperties {
        if (url == null) {
            throw new IllegalArgumentException("partner.url is required");
        }
        method = method == null || method.isBlank() ? "POST" : method.trim().toUpperCase();
        authHeader = authHeader == null || authHeader.isBlank() ? "Authorization" : authHeader.trim();
        authScheme = authScheme == null ? "" : authScheme.trim();
        body = body == null ? "" : body.trim();
        connectTimeout = connectTimeout == null ? Duration.ofSeconds(2) : connectTimeout;
        readTimeout = readTimeout == null ? Duration.ofSeconds(5) : readTimeout;
        retryAfter = retryAfter == null ? Duration.ofSeconds(30) : retryAfter;
    }

    /**
     * Retries are only safe for idempotent requests (RFC 9110, section 9.2.2). An explicit
     * {@code retryable} wins; otherwise the method decides.
     */
    public boolean idempotent() {
        if (retryable != null) {
            return retryable;
        }
        return switch (method) {
            case "GET", "HEAD", "OPTIONS", "PUT", "DELETE" -> true;
            default -> false;
        };
    }

    public boolean hasBody() {
        return !body.isEmpty();
    }

    public String authorizationValue(String token) {
        return authScheme.isEmpty() ? token : authScheme + " " + token;
    }
}
