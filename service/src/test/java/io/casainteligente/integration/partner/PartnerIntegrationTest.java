package io.casainteligente.integration.partner;

import static com.github.tomakehurst.wiremock.client.WireMock.aResponse;
import static com.github.tomakehurst.wiremock.client.WireMock.containing;
import static com.github.tomakehurst.wiremock.client.WireMock.equalTo;
import static com.github.tomakehurst.wiremock.client.WireMock.equalToJson;
import static com.github.tomakehurst.wiremock.client.WireMock.post;
import static com.github.tomakehurst.wiremock.client.WireMock.postRequestedFor;
import static com.github.tomakehurst.wiremock.client.WireMock.urlEqualTo;
import static com.github.tomakehurst.wiremock.core.WireMockConfiguration.wireMockConfig;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

import com.github.tomakehurst.wiremock.junit5.WireMockExtension;
import io.casainteligente.integration.token.TokenProvider;
import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.api.extension.RegisterExtension;
import org.mockito.Mockito;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = {
        "api-key.required=false",
        "partner.read-timeout=500ms",
        "partner.retry-after=30s",
        "resilience4j.retry.instances.partner.wait-duration=10ms",
        "resilience4j.circuitbreaker.instances.partner.sliding-window-size=6",
        "resilience4j.circuitbreaker.instances.partner.minimum-number-of-calls=6",
        "resilience4j.circuitbreaker.instances.partner.wait-duration-in-open-state=60s",
        "resilience4j.circuitbreaker.instances.partner.automatic-transition-from-open-to-half-open-enabled=false",
})
@ExtendWith(OutputCaptureExtension.class)
class PartnerIntegrationTest {

    static final String PATH = "/produtos/listar-dispositivos/v1";
    static final String TOKEN = "fake-token-value-for-tests";
    static final String NEW_TOKEN = "fake-renewed-token-for-tests";

    @RegisterExtension
    static WireMockExtension partner = WireMockExtension.newInstance().options(wireMockConfig().dynamicPort()).build();

    @DynamicPropertySource
    static void partnerUrl(DynamicPropertyRegistry registry) {
        registry.add("partner.url", () -> partner.baseUrl() + PATH);
    }

    @MockitoBean
    TokenProvider tokens;

    @Autowired
    CircuitBreakerRegistry circuitBreakers;

    @Value("${local.server.port}")
    int port;

    private final HttpClient http = HttpClient.newHttpClient();

    @BeforeEach
    void reset() {
        circuitBreakers.circuitBreaker("partner").reset();
        Mockito.reset(tokens);
        when(tokens.token()).thenReturn(TOKEN);
    }

    private HttpResponse<String> getPath(String path) throws Exception {
        return http.send(HttpRequest.newBuilder(URI.create("http://localhost:" + port + path)).GET().build(),
                HttpResponse.BodyHandlers.ofString());
    }

    @Test
    void okReturnsPartnerJsonUnchanged(CapturedOutput output) throws Exception {
        String body = "{\"dispositivos\":[{\"id\":\"abc\",\"nome\":\"Lâmpada\"}],\"extra\":true}";
        partner.stubFor(post(PATH).withHeader("Authorization", equalTo("Bearer " + TOKEN))
                .willReturn(aResponse().withStatus(200).withHeader("Content-Type", "application/json").withBody(body)));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).isEqualTo(body);
        assertThat(r.headers().firstValue("X-Request-Id")).isPresent();
        assertThat(output.getAll()).doesNotContain(TOKEN).contains("\"event\":\"upstream_call\"");
    }

    @Test
    void sendsConfiguredJsonBodyWithPost() throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(200)
                .withHeader("Content-Type", "application/json").withBody("[]")));

        getPath("/dispositivos");

        partner.verify(1, postRequestedFor(urlEqualTo(PATH))
                .withHeader("Authorization", equalTo("Bearer " + TOKEN))
                .withHeader("Content-Type", containing("application/json"))
                .withRequestBody(equalToJson("{\"tamanhoPagina\":20,\"pagina\":1,\"origem\":\"todos\"}")));
    }

    @Test
    void emptyListIsPassedThrough() throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(200)
                .withHeader("Content-Type", "application/json").withBody("[]")));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).isEqualTo("[]");
    }

    @Test
    void unauthorizedTwiceBecomes502AfterOneReload(CapturedOutput output) throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(401)));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(502);
        assertThat(r.headers().firstValue("Content-Type")).hasValueSatisfying(v -> assertThat(v).contains("problem+json"));
        assertThat(r.body()).doesNotContain(TOKEN);
        Mockito.verify(tokens).invalidate();
        partner.verify(2, postRequestedFor(urlEqualTo(PATH)));
        assertThat(output.getAll()).contains("\"event\":\"upstream_unauthorized\"").doesNotContain(TOKEN);
    }

    @Test
    void unauthorizedThenReloadedTokenSucceeds() throws Exception {
        when(tokens.token()).thenReturn(TOKEN, NEW_TOKEN);
        partner.stubFor(post(PATH).withHeader("Authorization", equalTo("Bearer " + TOKEN))
                .willReturn(aResponse().withStatus(401)));
        partner.stubFor(post(PATH).withHeader("Authorization", equalTo("Bearer " + NEW_TOKEN))
                .willReturn(aResponse().withStatus(200).withHeader("Content-Type", "application/json").withBody("[1]")));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).isEqualTo("[1]");
        Mockito.verify(tokens).invalidate();
    }

    @Test
    void serverErrorIsRetriedThreeTimesThen503(CapturedOutput output) throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(500)));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(503);
        assertThat(r.headers().firstValue("Retry-After")).hasValue("30");
        partner.verify(3, postRequestedFor(urlEqualTo(PATH)));
        assertThat(output.getAll()).contains("\"event\":\"upstream_failure\"");
    }

    @Test
    void clientErrorIsNotRetried() throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(404)));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(502);
        partner.verify(1, postRequestedFor(urlEqualTo(PATH)));
    }

    @Test
    void slowResponseTimesOutAnd503() throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(200).withFixedDelay(1500).withBody("[]")));

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(503);
        partner.verify(3, postRequestedFor(urlEqualTo(PATH)));
    }

    @Test
    void circuitOpensAndStopsCallingPartner(CapturedOutput output) throws Exception {
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(503)));

        getPath("/dispositivos"); // 3 failed calls
        getPath("/dispositivos"); // 6 failed calls: window full, 100% failure -> OPEN
        assertThat(circuitBreakers.circuitBreaker("partner").getState()).isEqualTo(CircuitBreaker.State.OPEN);
        partner.resetRequests();

        HttpResponse<String> r = getPath("/dispositivos");

        assertThat(r.statusCode()).isEqualTo(503);
        assertThat(r.body()).contains("upstream-circuit-open");
        partner.verify(0, postRequestedFor(urlEqualTo(PATH)));
        assertThat(output.getAll()).contains("\"event\":\"circuit_open\"");
    }

    @Test
    void healthDoesNotCallPartner() throws Exception {
        HttpResponse<String> r = getPath("/health");

        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).isEqualTo("{\"status\":\"UP\"}");
        partner.verify(0, postRequestedFor(urlEqualTo(PATH)));
        Mockito.verifyNoInteractions(tokens);
    }
}
