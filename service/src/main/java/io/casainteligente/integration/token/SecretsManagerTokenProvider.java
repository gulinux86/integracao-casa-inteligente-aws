package io.casainteligente.integration.token;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.function.Function;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Reads a secret (the partner token or the client API key) from AWS Secrets Manager at runtime
 * and caches it for a short TTL, so a rotated value is picked up without a redeploy.
 *
 * <p>Logs name the secret by a fixed label ({@code partner-token}, {@code api-key}), never by its
 * ARN, which carries the AWS account ID.
 */
public class SecretsManagerTokenProvider implements TokenProvider {

    private static final Logger log = LoggerFactory.getLogger(SecretsManagerTokenProvider.class);

    public static final String PARTNER_TOKEN = "partner-token";
    public static final String API_KEY = "api-key";

    private final Function<String, String> fetcher;
    private final String secretId;
    private final String label;
    private final Duration ttl;
    private final Clock clock;

    private volatile Cached cached;

    private record Cached(String value, Instant expiresAt) { }

    public SecretsManagerTokenProvider(Function<String, String> fetcher, String secretId, Duration ttl, Clock clock) {
        this(fetcher, secretId, PARTNER_TOKEN, ttl, clock);
    }

    public SecretsManagerTokenProvider(Function<String, String> fetcher, String secretId, String label,
                                       Duration ttl, Clock clock) {
        this.fetcher = fetcher;
        this.secretId = secretId;
        this.label = label;
        this.ttl = ttl;
        this.clock = clock;
    }

    @Override
    public String token() {
        Cached current = cached;
        if (current != null && clock.instant().isBefore(current.expiresAt())) {
            return current.value();
        }
        synchronized (this) {
            current = cached;
            if (current != null && clock.instant().isBefore(current.expiresAt())) {
                return current.value();
            }
            String value = load();
            cached = new Cached(value, clock.instant().plus(ttl));
            return value;
        }
    }

    @Override
    public void invalidate() {
        cached = null;
    }

    private String load() {
        String value;
        try {
            value = fetcher.apply(secretId);
        } catch (RuntimeException e) {
            // Exception message from the SDK carries the error code (e.g. AccessDeniedException), never the value.
            log.atError().addKeyValue("event", "secret_access_failure")
                    .addKeyValue("secret", label)
                    .addKeyValue("errorType", e.getClass().getSimpleName())
                    .log("could not read secret {} from Secrets Manager", label);
            throw new TokenUnavailableException(label + " unavailable", e);
        }
        if (value == null || value.isBlank()) {
            log.atError().addKeyValue("event", "secret_access_failure")
                    .addKeyValue("secret", label)
                    .addKeyValue("errorType", "EmptySecret")
                    .log("secret {} has no value; run the manual put-secret-value step", label);
            throw new TokenUnavailableException(label + " secret is empty", null);
        }
        log.atInfo().addKeyValue("event", "secret_loaded").addKeyValue("secret", label)
                .log("secret {} loaded from Secrets Manager", label);
        return value.trim();
    }
}
