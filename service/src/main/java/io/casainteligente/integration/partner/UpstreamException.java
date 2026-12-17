package io.casainteligente.integration.partner;

/** Base type for partner call failures. Messages never contain the token. */
public abstract class UpstreamException extends RuntimeException {

    private final int upstreamStatus;

    protected UpstreamException(String message, int upstreamStatus, Throwable cause) {
        super(message, cause);
        this.upstreamStatus = upstreamStatus;
    }

    /** Partner HTTP status, or 0 when no response was received. */
    public int upstreamStatus() {
        return upstreamStatus;
    }

    /** Partner answered 5xx. Retried and recorded by the circuit breaker. */
    public static final class ServerError extends UpstreamException {
        public ServerError(int status) {
            super("partner returned " + status, status, null);
        }
    }

    /** No response in time, or connection failure. Retried and recorded by the circuit breaker. */
    public static final class Timeout extends UpstreamException {
        public Timeout(Throwable cause) {
            super("partner did not answer in time", 0, cause);
        }
    }

    /** Partner answered 401 or 403. Never retried; triggers one token refresh. */
    public static final class Unauthorized extends UpstreamException {
        public Unauthorized(int status) {
            super("partner rejected the credentials with " + status, status, null);
        }
    }

    /** Any other 4xx. Never retried. */
    public static final class ClientError extends UpstreamException {
        public ClientError(int status) {
            super("partner returned " + status, status, null);
        }
    }
}
