package io.casainteligente.integration.token;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.function.Function;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Reads the token from AWS Secrets Manager at runtime and caches it for a short TTL, so a
 * rotated token is picked up without a redeploy.
 */
public class SecretsManagerTokenProvider implements TokenProvider {

    private static final Logger log = LoggerFactory.getLogger(SecretsManagerTokenProvider.class);

    private final Function<String, String> fetcher;
    private final String secretId;
    private final Duration ttl;
    private final Clock clock;

    private volatile Cached cached;

    private record Cached(String value, Instant expiresAt) { }

    public SecretsManagerTokenProvider(Function<String, String> fetcher, String secretId, Duration ttl, Clock clock) {
        this.fetcher = fetcher;
        this.secretId = secretId;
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
                    .addKeyValue("errorType", e.getClass().getSimpleName())
                    .log("could not read partner token from Secrets Manager");
            throw new TokenUnavailableException("partner token unavailable", e);
        }
        if (value == null || value.isBlank()) {
            log.atError().addKeyValue("event", "secret_access_failure")
                    .addKeyValue("errorType", "EmptySecret")
                    .log("partner token secret has no value; run the manual put-secret-value step");
            throw new TokenUnavailableException("partner token secret is empty", null);
        }
        log.atInfo().addKeyValue("event", "secret_loaded").log("partner token loaded from Secrets Manager");
        return value.trim();
    }
}
