package io.casainteligente.integration.security;

/** Supplies the expected API key (cached read from Secrets Manager). Never logged. */
@FunctionalInterface
public interface ApiKeySource {

    String expectedKey();
}
