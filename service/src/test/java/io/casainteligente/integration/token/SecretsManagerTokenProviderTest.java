package io.casainteligente.integration.token;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.function.Function;
import org.junit.jupiter.api.Test;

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
}
