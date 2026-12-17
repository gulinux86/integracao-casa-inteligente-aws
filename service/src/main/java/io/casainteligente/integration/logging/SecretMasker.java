package io.casainteligente.integration.logging;

import java.util.regex.Pattern;

/** Masks values that look like credentials before anything reaches the log output. */
public final class SecretMasker {

    static final String MASK = "***";

    private static final Pattern AUTH_HEADER = Pattern.compile(
            "(?i)((?:authorization|x-api-key|api[_-]?key|token|secret|password)\"?\\s*[:=]\\s*\"?)(?:bearer\\s+|basic\\s+)?[^\\s,\"';}\\]]+");
    private static final Pattern BEARER = Pattern.compile("(?i)\\b(bearer|basic)\\s+[A-Za-z0-9._~+/=-]{6,}");
    private static final Pattern JWT = Pattern.compile("eyJ[A-Za-z0-9_-]{5,}\\.[A-Za-z0-9_-]{5,}\\.[A-Za-z0-9_-]{5,}");
    private static final Pattern LONG_OPAQUE = Pattern.compile("\\b[A-Za-z0-9+/_-]{32,}={0,2}");

    private SecretMasker() {
    }

    public static String mask(String input) {
        if (input == null || input.isEmpty()) {
            return input;
        }
        String out = AUTH_HEADER.matcher(input).replaceAll("$1" + MASK);
        out = BEARER.matcher(out).replaceAll("$1 " + MASK);
        out = JWT.matcher(out).replaceAll(MASK);
        return LONG_OPAQUE.matcher(out).replaceAll(MASK);
    }
}
