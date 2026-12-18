package io.casainteligente.integration.web;

import static org.assertj.core.api.Assertions.assertThat;

import io.casainteligente.integration.config.PartnerProperties;
import io.casainteligente.integration.partner.UpstreamException;
import io.casainteligente.integration.token.TokenUnavailableException;
import java.net.URI;
import java.net.SocketTimeoutException;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;

class ProblemHandlerTest {

    private final ProblemHandler handler = new ProblemHandler(new PartnerProperties(
            URI.create("http://partner"), "POST", null, "Bearer", null, null, null, null, Duration.ofSeconds(30)));

    @Test
    void serverErrorBecomes503WithRetryAfter() {
        ResponseEntity<ProblemDetail> r = handler.unavailable(new UpstreamException.ServerError(500));
        assertThat(r.getStatusCode().value()).isEqualTo(503);
        assertThat(r.getHeaders().getFirst(HttpHeaders.RETRY_AFTER)).isEqualTo("30");
        assertThat(r.getBody().getType().toString()).endsWith("upstream-unavailable");
    }

    @Test
    void timeoutBecomes503() {
        ResponseEntity<ProblemDetail> r = handler.unavailable(new UpstreamException.Timeout(new SocketTimeoutException()));
        assertThat(r.getStatusCode().value()).isEqualTo(503);
    }

    @Test
    void unauthorizedBecomes502WithoutRetryAfterNorSecret() {
        ResponseEntity<ProblemDetail> r = handler.unauthorized(new UpstreamException.Unauthorized(401));
        assertThat(r.getStatusCode().value()).isEqualTo(502);
        assertThat(r.getHeaders().containsHeader(HttpHeaders.RETRY_AFTER)).isFalse();
        assertThat(r.getBody().getDetail()).doesNotContainIgnoringCase("bearer");
    }

    @Test
    void forbiddenAlsoBecomes502() {
        assertThat(handler.unauthorized(new UpstreamException.Unauthorized(403)).getStatusCode().value()).isEqualTo(502);
    }

    @Test
    void otherClientErrorBecomes502() {
        assertThat(handler.clientError(new UpstreamException.ClientError(404)).getStatusCode().value()).isEqualTo(502);
    }

    @Test
    void missingCredentialBecomes503() {
        ResponseEntity<ProblemDetail> r = handler.tokenUnavailable(new TokenUnavailableException("x", null));
        assertThat(r.getStatusCode().value()).isEqualTo(503);
    }
}
