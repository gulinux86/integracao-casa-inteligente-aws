package io.casainteligente.integration.web;

import io.casainteligente.integration.config.PartnerProperties;
import io.casainteligente.integration.partner.UpstreamException;
import io.casainteligente.integration.token.TokenUnavailableException;
import io.github.resilience4j.circuitbreaker.CallNotPermittedException;
import java.net.URI;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

/**
 * Maps partner failures to RFC 9457 (former RFC 7807) problem responses. Bodies are fixed
 * strings: no exception message, header or token value is echoed to the client.
 */
@RestControllerAdvice
public class ProblemHandler {

    private final long retryAfterSeconds;

    public ProblemHandler(PartnerProperties props) {
        this.retryAfterSeconds = props.retryAfter().toSeconds();
    }

    @ExceptionHandler({UpstreamException.ServerError.class, UpstreamException.Timeout.class})
    ResponseEntity<ProblemDetail> unavailable(UpstreamException e) {
        return problem(HttpStatus.SERVICE_UNAVAILABLE, "upstream-unavailable",
                "Parceiro indisponível", "O parceiro não respondeu a tempo ou devolveu erro. Tente novamente.", true);
    }

    @ExceptionHandler(CallNotPermittedException.class)
    ResponseEntity<ProblemDetail> circuitOpen(CallNotPermittedException e) {
        return problem(HttpStatus.SERVICE_UNAVAILABLE, "upstream-circuit-open",
                "Parceiro indisponível", "Chamadas ao parceiro suspensas temporariamente após falhas seguidas.", true);
    }

    @ExceptionHandler(UpstreamException.Unauthorized.class)
    ResponseEntity<ProblemDetail> unauthorized(UpstreamException.Unauthorized e) {
        return problem(HttpStatus.BAD_GATEWAY, "upstream-auth-failed",
                "Falha de autenticação com o parceiro", "O parceiro recusou a credencial do serviço.", false);
    }

    @ExceptionHandler(UpstreamException.ClientError.class)
    ResponseEntity<ProblemDetail> clientError(UpstreamException.ClientError e) {
        return problem(HttpStatus.BAD_GATEWAY, "upstream-bad-response",
                "Resposta inesperada do parceiro", "O parceiro recusou a requisição.", false);
    }

    @ExceptionHandler(TokenUnavailableException.class)
    ResponseEntity<ProblemDetail> tokenUnavailable(TokenUnavailableException e) {
        return problem(HttpStatus.SERVICE_UNAVAILABLE, "credential-unavailable",
                "Credencial indisponível", "O serviço não conseguiu ler a credencial do parceiro.", true);
    }

    private ResponseEntity<ProblemDetail> problem(HttpStatus status, String type, String title, String detail,
                                                  boolean retryable) {
        ProblemDetail body = ProblemDetail.forStatusAndDetail(status, detail);
        body.setType(URI.create("urn:casa-inteligente:problem:" + type));
        body.setTitle(title);
        ResponseEntity.BodyBuilder builder = ResponseEntity.status(status);
        if (retryable) {
            builder.header(HttpHeaders.RETRY_AFTER, Long.toString(retryAfterSeconds));
        }
        return builder.body(body);
    }
}
