package io.casainteligente.integration.logging;

import static org.assertj.core.api.Assertions.assertThat;

import ch.qos.logback.classic.Level;
import ch.qos.logback.classic.LoggerContext;
import ch.qos.logback.classic.spi.LoggingEvent;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.slf4j.event.KeyValuePair;

class MaskingJsonFormatterTest {

    // Generated at runtime: no credential-looking literal is committed.
    private static final String TOKEN = UUID.randomUUID().toString().replace("-", "")
            + UUID.randomUUID().toString().replace("-", "");

    private final MaskingJsonFormatter formatter = new MaskingJsonFormatter();

    private LoggingEvent event(Map<String, String> mdc, String message, Object... args) {
        LoggerContext ctx = new LoggerContext();
        LoggingEvent e = new LoggingEvent("fqcn", ctx.getLogger("test"), Level.INFO, message, null, args);
        e.setMDCPropertyMap(mdc);
        return e;
    }

    @Test
    void tokenNeverAppearsInAnyField() {
        LoggingEvent e = event(Map.of("requestId", "req-12345678", "header", "Authorization=" + TOKEN),
                "calling partner with Authorization: Bearer {} and raw {}", TOKEN, TOKEN);
        e.setKeyValuePairs(List.of(new KeyValuePair("event", "upstream_call"),
                new KeyValuePair("authorization", "Bearer " + TOKEN),
                new KeyValuePair("upstreamStatus", 200)));
        e.setThrowableProxy(new ch.qos.logback.classic.spi.ThrowableProxy(
                new IllegalStateException("token=" + TOKEN)));

        String json = formatter.format(e);

        assertThat(json).doesNotContain(TOKEN);
        assertThat(json).contains("\"event\":\"upstream_call\"").contains("\"upstreamStatus\":200")
                .contains("\"requestId\":\"req-12345678\"").contains("***");
    }

    @Test
    void outputIsSingleLineJsonWithRequiredFields() {
        LoggingEvent e = event(Map.of(), "line1\nline2 \"quoted\"");
        e.setKeyValuePairs(List.of(new KeyValuePair("event", "upstream_failure"),
                new KeyValuePair("upstreamLatencyMs", 12L)));

        String json = formatter.format(e);

        assertThat(json.strip()).doesNotContain("\n").startsWith("{\"timestamp\":\"").endsWith("}");
        assertThat(json).contains("\"level\":\"INFO\"").contains("\"message\":\"line1\\nline2 \\\"quoted\\\"\"")
                .contains("\"upstreamLatencyMs\":12");
    }

    @Test
    void correlationIdsAreKept() {
        String id = UUID.randomUUID().toString();
        String json = formatter.format(event(Map.of("requestId", id, "traceId", "1-67891233-abcdef012345678912345678"), "ok"));
        assertThat(json).contains("\"requestId\":\"" + id + "\"").contains("1-67891233-abcdef012345678912345678");
    }

    @Test
    void maskerCoversCommonShapes() {
        String jwt = "eyJhbGciOiJIUzI1NiJ9." + "eyJzdWIiOiJ4In0." + "c2lnbmF0dXJlLXZhbHVl";
        assertThat(SecretMasker.mask("Authorization: Basic dXNlcjpwYXNz")).doesNotContain("dXNlcjpwYXNz");
        assertThat(SecretMasker.mask("x-api-key=abc123def")).doesNotContain("abc123def");
        assertThat(SecretMasker.mask("got " + jwt)).doesNotContain(jwt);
        assertThat(SecretMasker.mask("plain message 200 OK")).isEqualTo("plain message 200 OK");
    }
}
