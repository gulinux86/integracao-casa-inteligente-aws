package io.casainteligente.integration.config;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import org.junit.jupiter.api.Test;

class PartnerPropertiesTest {

    private static PartnerProperties props(String method, String body, Boolean retryable) {
        return new PartnerProperties(URI.create("http://partner"), method, null, "Bearer", body, retryable,
                null, null, null);
    }

    @Test
    void defaultsToPostWithoutBody() {
        PartnerProperties p = props(null, null, null);
        assertThat(p.method()).isEqualTo("POST");
        assertThat(p.hasBody()).isFalse();
    }

    @Test
    void postIsNotRetriedUnlessMarkedRetryable() {
        assertThat(props("POST", null, null).idempotent()).isFalse();
        assertThat(props("POST", null, true).idempotent()).isTrue();
    }

    @Test
    void explicitRetryableOverridesIdempotentMethod() {
        assertThat(props("GET", null, null).idempotent()).isTrue();
        assertThat(props("GET", null, false).idempotent()).isFalse();
    }

    @Test
    void blankBodyMeansNoBody() {
        assertThat(props("POST", "  ", null).hasBody()).isFalse();
        assertThat(props("POST", "{\"pagina\":1}", null).hasBody()).isTrue();
    }
}
