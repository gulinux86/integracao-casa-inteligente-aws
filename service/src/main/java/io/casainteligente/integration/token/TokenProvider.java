package io.casainteligente.integration.token;

/** Supplies the partner token. Implementations must never log the value. */
public interface TokenProvider {

    String token();

    /** Drops any cached value so the next call reads the source again. */
    void invalidate();
}
