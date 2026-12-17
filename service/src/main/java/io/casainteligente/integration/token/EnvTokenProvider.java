package io.casainteligente.integration.token;

/** Local development only (profile "local"); guarded in AppConfig. */
public class EnvTokenProvider implements TokenProvider {

    private final String value;

    public EnvTokenProvider(String value) {
        if (value == null || value.isBlank()) {
            throw new IllegalStateException("token environment variable is empty");
        }
        this.value = value.trim();
    }

    @Override
    public String token() {
        return value;
    }

    @Override
    public void invalidate() {
        // Nothing cached.
    }
}
