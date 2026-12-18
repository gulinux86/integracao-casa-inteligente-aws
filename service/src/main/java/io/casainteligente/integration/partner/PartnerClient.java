package io.casainteligente.integration.partner;

import io.casainteligente.integration.config.PartnerProperties;
import io.casainteligente.integration.token.TokenProvider;
import io.github.resilience4j.circuitbreaker.CallNotPermittedException;
import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import io.github.resilience4j.retry.Retry;
import io.github.resilience4j.retry.RetryRegistry;
import java.util.function.Supplier;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;

/**
 * Calls the partner endpoint. Order of protections, outermost first:
 * token refresh on 401 (once) -> retry (idempotent requests only) -> circuit breaker -> HTTP call.
 */
@Component
public class PartnerClient {

    static final String INSTANCE = "partner";
    private static final Logger log = LoggerFactory.getLogger(PartnerClient.class);

    private final RestClient restClient;
    private final PartnerProperties props;
    private final TokenProvider tokens;
    private final CircuitBreaker circuitBreaker;
    private final Retry retry;

    public PartnerClient(RestClient partnerRestClient, PartnerProperties props, TokenProvider tokens,
                         CircuitBreakerRegistry circuitBreakers, RetryRegistry retries) {
        this.restClient = partnerRestClient;
        this.props = props;
        this.tokens = tokens;
        this.circuitBreaker = circuitBreakers.circuitBreaker(INSTANCE);
        this.retry = retries.retry(INSTANCE);
        circuitBreaker.getEventPublisher().onStateTransition(e -> {
            if (e.getStateTransition().getToState() == CircuitBreaker.State.OPEN) {
                log.atWarn().addKeyValue("event", "circuit_open")
                        .addKeyValue("transition", e.getStateTransition().name())
                        .log("partner circuit breaker opened");
            } else {
                log.atInfo().addKeyValue("event", "circuit_state_change")
                        .addKeyValue("transition", e.getStateTransition().name())
                        .log("partner circuit breaker changed state");
            }
        });
        retry.getEventPublisher().onRetry(e -> log.atWarn()
                .addKeyValue("event", "upstream_retry")
                .addKeyValue("attempt", e.getNumberOfRetryAttempts())
                .addKeyValue("errorType", e.getLastThrowable() == null ? "" : e.getLastThrowable().getClass().getSimpleName())
                .log("retrying partner call"));
    }

    public UpstreamResponse listDevices() {
        try {
            return guarded();
        } catch (UpstreamException.Unauthorized first) {
            log.atWarn().addKeyValue("event", "upstream_token_refresh")
                    .addKeyValue("upstreamStatus", first.upstreamStatus())
                    .log("partner rejected the token; reloading it once");
            tokens.invalidate();
            try {
                return guarded();
            } catch (UpstreamException.Unauthorized second) {
                log.atError().addKeyValue("event", "upstream_unauthorized")
                        .addKeyValue("upstreamStatus", second.upstreamStatus())
                        .log("partner rejected the token after reload; token probably expired");
                throw second;
            }
        }
    }

    private UpstreamResponse guarded() {
        Supplier<UpstreamResponse> call = CircuitBreaker.decorateSupplier(circuitBreaker, this::call);
        if (props.idempotent()) {
            call = Retry.decorateSupplier(retry, call);
        }
        try {
            return call.get();
        } catch (CallNotPermittedException e) {
            log.atWarn().addKeyValue("event", "circuit_open")
                    .log("partner circuit breaker is open; call rejected without reaching the partner");
            throw e;
        } catch (UpstreamException.ServerError | UpstreamException.Timeout e) {
            log.atError().addKeyValue("event", "upstream_failure")
                    .addKeyValue("upstreamStatus", e.upstreamStatus())
                    .addKeyValue("errorType", e.getClass().getSimpleName())
                    .log("partner call failed after retries");
            throw e;
        }
    }

    private UpstreamResponse call() {
        String token = tokens.token();
        long start = System.nanoTime();
        try {
            RestClient.RequestBodySpec spec = restClient.method(HttpMethod.valueOf(props.method()))
                    .uri(props.url())
                    .header(props.authHeader(), props.authorizationValue(token))
                    .accept(MediaType.APPLICATION_JSON);
            if (props.hasBody()) {
                spec = spec.contentType(MediaType.APPLICATION_JSON).body(props.body());
            }
            return spec.exchange((request, response) -> {
                        int status = response.getStatusCode().value();
                        long latencyMs = (System.nanoTime() - start) / 1_000_000;
                        log.atInfo().addKeyValue("event", "upstream_call")
                                .addKeyValue("upstreamStatus", status)
                                .addKeyValue("upstreamLatencyMs", latencyMs)
                                .log("partner answered");
                        if (status == 401 || status == 403) {
                            throw new UpstreamException.Unauthorized(status);
                        }
                        if (status >= 500) {
                            throw new UpstreamException.ServerError(status);
                        }
                        if (status >= 400) {
                            throw new UpstreamException.ClientError(status);
                        }
                        MediaType type = response.getHeaders().getContentType();
                        return new UpstreamResponse(response.getBody().readAllBytes(),
                                type == null ? MediaType.APPLICATION_JSON_VALUE : type.toString());
                    });
        } catch (ResourceAccessException e) {
            long latencyMs = (System.nanoTime() - start) / 1_000_000;
            log.atWarn().addKeyValue("event", "upstream_timeout")
                    .addKeyValue("upstreamStatus", 0)
                    .addKeyValue("upstreamLatencyMs", latencyMs)
                    .addKeyValue("errorType", e.getCause() == null ? e.getClass().getSimpleName() : e.getCause().getClass().getSimpleName())
                    .log("partner did not answer");
            throw new UpstreamException.Timeout(e);
        }
    }
}
