package io.casainteligente.integration.security;

import static com.github.tomakehurst.wiremock.client.WireMock.aResponse;
import static com.github.tomakehurst.wiremock.client.WireMock.post;
import static com.github.tomakehurst.wiremock.client.WireMock.postRequestedFor;
import static com.github.tomakehurst.wiremock.client.WireMock.urlEqualTo;
import static com.github.tomakehurst.wiremock.core.WireMockConfiguration.wireMockConfig;
import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.when;

import com.github.tomakehurst.wiremock.junit5.WireMockExtension;
import io.casainteligente.integration.token.TokenProvider;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.api.extension.RegisterExtension;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT, properties = {
        "api-key.required=true",
        "api-key.secret-id=casa-inteligente-test-api-key",
})
@ExtendWith(OutputCaptureExtension.class)
class ApiKeyIntegrationTest {

    static final String PATH = "/produtos/listar-dispositivos/v1";
    static final String API_KEY = "fake-client-api-key-for-tests";

    @RegisterExtension
    static WireMockExtension partner = WireMockExtension.newInstance().options(wireMockConfig().dynamicPort()).build();

    @DynamicPropertySource
    static void partnerUrl(DynamicPropertyRegistry registry) {
        registry.add("partner.url", () -> partner.baseUrl() + PATH);
    }

    @MockitoBean
    TokenProvider tokens;

    @MockitoBean
    ApiKeySource apiKeys;

    @Value("${local.server.port}")
    int port;

    private final HttpClient http = HttpClient.newHttpClient();

    @BeforeEach
    void setUp() {
        when(tokens.token()).thenReturn("fake-token-value-for-tests");
        when(apiKeys.expectedKey()).thenReturn(API_KEY);
        partner.stubFor(post(PATH).willReturn(aResponse().withStatus(200)
                .withHeader("Content-Type", "application/json").withBody("[]")));
    }

    private HttpResponse<String> call(String path, String key) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(URI.create("http://localhost:" + port + path)).GET();
        if (key != null) {
            b.header("X-API-Key", key);
        }
        return http.send(b.build(), HttpResponse.BodyHandlers.ofString());
    }

    @Test
    void withoutKeyIs401AndPartnerIsNotCalled(CapturedOutput output) throws Exception {
        HttpResponse<String> r = call("/dispositivos", null);
        assertThat(r.statusCode()).isEqualTo(401);
        partner.verify(0, postRequestedFor(urlEqualTo(PATH)));
        assertThat(output.getAll()).contains("\"event\":\"client_unauthorized\"");
    }

    @Test
    void wrongKeyIs401AndNeverLogged(CapturedOutput output) throws Exception {
        String wrong = "wrong-key-that-must-not-be-logged";
        assertThat(call("/dispositivos", wrong).statusCode()).isEqualTo(401);
        assertThat(output.getAll()).doesNotContain(wrong).doesNotContain(API_KEY);
    }

    @Test
    void validKeyReachesPartner() throws Exception {
        HttpResponse<String> r = call("/dispositivos", API_KEY);
        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).isEqualTo("[]");
    }

    @Test
    void healthWithoutKeyIs200() throws Exception {
        assertThat(call("/health", null).statusCode()).isEqualTo(200);
    }
}
