package io.casainteligente.integration.partner;

/** Partner body returned unchanged, with its content type. */
public record UpstreamResponse(byte[] body, String contentType) { }
