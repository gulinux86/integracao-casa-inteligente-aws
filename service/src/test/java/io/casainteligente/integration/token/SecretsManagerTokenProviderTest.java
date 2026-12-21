package io.casainteligente.integration.token;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.function.Function;
import ch.qos.logback.classic.Logger;
import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.core.read.ListAppender;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.slf4j.LoggerFactory;

class SecretsManagerTokenProviderTest {

    static final class MutableClock extends Clock {
        Instant now = Instant.parse("2026-01-01T00:00:00Z");

        @Override
        public java.time.ZoneId getZone() {
            return ZoneOffset.UTC;
        }

        @Override
        public Clock withZone(java.time.ZoneId zone) {
            return this;
        }

        @Override
        public Instant instant() {
            return now;
        }
    }

    private final AtomicInteger calls = new AtomicInteger();
    private final MutableClock clock = new MutableClock();
    private final Function<String, String> fetcher = id -> "value-" + calls.incrementAndGet();
    private final SecretsManagerTokenProvider provider =
            new SecretsManagerTokenProvider(fetcher, "casa-inteligente-dev-partner-token", Duration.ofSeconds(300), clock);

    private final ListAppender<ILoggingEvent> logs = new ListAppender<>();
    private final Logger logger = (Logger) LoggerFactory.getLogger(SecretsManagerTokenProvider.class);

    @BeforeEach
    void captureLogs() {
        logs.start();
        logger.addAppender(logs);
    }

    @AfterEach
    void releaseLogs() {
        logger.detachAppender(logs);
    }

    private ILoggingEvent lastLog() {
        return logs.list.get(logs.list.size() - 1);
    }

    private static String kv(ILoggingEvent event, String key) {
        return event.getKeyValuePairs().stream()
                .filter(p -> p.key.equals(key)).map(p -> String.valueOf(p.value)).findFirst().orElse(null);
    }

    @Test
    void cachesWithinTtl() {
        assertThat(provider.token()).isEqualTo("value-1");
        clock.now = clock.now.plusSeconds(299);
        assertThat(provider.token()).isEqualTo("value-1");
        assertThat(calls).hasValue(1);
    }

    @Test
    void reloadsAfterTtl() {
        provider.token();
        clock.now = clock.now.plusSeconds(300);
        assertThat(provider.token()).isEqualTo("value-2");
    }

    @Test
    void invalidateForcesReload() {
        provider.token();
        provider.invalidate();
        assertThat(provider.token()).isEqualTo("value-2");
        assertThat(calls).hasValue(2);
    }

    @Test
    void failureIsWrappedWithoutValue() {
        SecretsManagerTokenProvider failing = new SecretsManagerTokenProvider(
                id -> { throw new IllegalStateException("AccessDeniedException"); }, "id", Duration.ofSeconds(1), clock);
        assertThatThrownBy(failing::token).isInstanceOf(TokenUnavailableException.class);
    }

    @Test
    void emptySecretIsRejected() {
        SecretsManagerTokenProvider empty = new SecretsManagerTokenProvider(id -> " ", "id", Duration.ofSeconds(1), clock);
        assertThatThrownBy(empty::token).isInstanceOf(TokenUnavailableException.class);
    }

    @Test
    void failureNamesTheSecretThatFailed() {
        SecretsManagerTokenProvider apiKey = new SecretsManagerTokenProvider(
                id -> { throw new IllegalStateException("ResourceNotFoundException"); },
                "arn:aws:secretsmanager:us-east-1:000000000000:secret:casa-inteligente-dev-api-key",
                SecretsManagerTokenProvider.API_KEY, Duration.ofSeconds(1), clock);

        assertThatThrownBy(apiKey::token).isInstanceOf(TokenUnavailableException.class)
                .hasMessageContaining("api-key");
        ILoggingEvent event = lastLog();
        assertThat(kv(event, "event")).isEqualTo("secret_access_failure");
        assertThat(kv(event, "secret")).isEqualTo("api-key");
        assertThat(event.getFormattedMessage()).contains("api-key").doesNotContain("partner");
        // O ARN (com o ID da conta) nunca vai para o log.
        assertThat(event.getFormattedMessage()).doesNotContain("000000000000");
    }

    @Test
    void emptySecretNamesTheSecret() {
        SecretsManagerTokenProvider apiKey = new SecretsManagerTokenProvider(
                id -> "", "id", SecretsManagerTokenProvider.API_KEY, Duration.ofSeconds(1), clock);

        assertThatThrownBy(apiKey::token).isInstanceOf(TokenUnavailableException.class);
        assertThat(kv(lastLog(), "secret")).isEqualTo("api-key");
        assertThat(kv(lastLog(), "errorType")).isEqualTo("EmptySecret");
    }

    @Test
    void partnerTokenIsTheDefaultLabel() {
        provider.token();
        assertThat(kv(lastLog(), "event")).isEqualTo("secret_loaded");
        assertThat(kv(lastLog(), "secret")).isEqualTo("partner-token");
        assertThat(lastLog().getFormattedMessage()).isEqualTo("secret partner-token loaded from Secrets Manager");
    }
}
