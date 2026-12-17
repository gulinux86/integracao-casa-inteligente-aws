package io.casainteligente.integration.logging;

import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.classic.spi.IThrowableProxy;
import ch.qos.logback.classic.spi.ThrowableProxyUtil;
import java.time.Instant;
import java.util.Map;
import java.util.Set;
import org.slf4j.event.KeyValuePair;
import org.springframework.boot.logging.structured.StructuredLogFormatter;

/**
 * One JSON object per line on stdout, shaped for CloudWatch Logs metric filters:
 * timestamp, level, logger, message, requestId, traceId (when present) and every
 * key/value pair of the event (event, upstreamStatus, upstreamLatencyMs, ...).
 * Every string goes through {@link SecretMasker}.
 */
public class MaskingJsonFormatter implements StructuredLogFormatter<ILoggingEvent> {

    private static final Set<String> RESERVED = Set.of("timestamp", "level", "logger", "message", "error");
    /** Correlation ids are generated or validated by RequestIdFilter; masking them would break log correlation. */
    private static final Set<String> CORRELATION_IDS = Set.of("requestId", "traceId");

    @Override
    public String format(ILoggingEvent event) {
        StringBuilder sb = new StringBuilder(256).append('{');
        field(sb, "timestamp", Instant.ofEpochMilli(event.getTimeStamp()).toString(), true);
        field(sb, "level", event.getLevel().toString(), false);
        field(sb, "logger", event.getLoggerName(), false);
        field(sb, "message", SecretMasker.mask(event.getFormattedMessage()), false);
        Map<String, String> mdc = event.getMDCPropertyMap();
        if (mdc != null) {
            mdc.forEach((k, v) -> {
                if (!RESERVED.contains(k)) {
                    field(sb, k, CORRELATION_IDS.contains(k) ? v : SecretMasker.mask(v), false);
                }
            });
        }
        if (event.getKeyValuePairs() != null) {
            for (KeyValuePair kv : event.getKeyValuePairs()) {
                if (RESERVED.contains(kv.key)) {
                    continue;
                }
                if (kv.value instanceof Number || kv.value instanceof Boolean) {
                    sb.append(",\"").append(escape(kv.key)).append("\":").append(kv.value);
                } else {
                    field(sb, kv.key, SecretMasker.mask(String.valueOf(kv.value)), false);
                }
            }
        }
        IThrowableProxy error = event.getThrowableProxy();
        if (error != null) {
            field(sb, "error", SecretMasker.mask(ThrowableProxyUtil.asString(error)), false);
        }
        return sb.append("}\n").toString();
    }

    private static void field(StringBuilder sb, String key, String value, boolean first) {
        if (!first) {
            sb.append(',');
        }
        sb.append('"').append(escape(key)).append("\":\"").append(escape(value == null ? "" : value)).append('"');
    }

    static String escape(String s) {
        StringBuilder out = new StringBuilder(s.length() + 8);
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '"' -> out.append("\\\"");
                case '\\' -> out.append("\\\\");
                case '\n' -> out.append("\\n");
                case '\r' -> out.append("\\r");
                case '\t' -> out.append("\\t");
                default -> {
                    if (c < 0x20) {
                        out.append(String.format("\\u%04x", (int) c));
                    } else {
                        out.append(c);
                    }
                }
            }
        }
        return out.toString();
    }
}
