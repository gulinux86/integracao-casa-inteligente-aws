package io.casainteligente.integration.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import io.casainteligente.integration.config.ApiKeyProperties;
import io.casainteligente.integration.token.TokenUnavailableException;
import jakarta.servlet.FilterChain;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

class ApiKeyFilterTest {

    private static final String KEY = "fake-api-key-for-unit-tests";

    @SuppressWarnings("unchecked")
    private ApiKeyFilter filter(boolean required, ApiKeySource source) {
        ObjectProvider<ApiKeySource> provider = mock(ObjectProvider.class);
        when(provider.getObject()).thenReturn(source);
        return new ApiKeyFilter(new ApiKeyProperties(required, "id", Duration.ofSeconds(1), null), provider);
    }

    private MockHttpServletResponse run(ApiKeyFilter f, String path, String key, FilterChain chain) throws Exception {
        MockHttpServletRequest req = new MockHttpServletRequest("GET", path);
        req.setRequestURI(path);
        if (key != null) {
            req.addHeader("X-API-Key", key);
        }
        MockHttpServletResponse res = new MockHttpServletResponse();
        f.doFilter(req, res, chain);
        return res;
    }

    @Test
    void validKeyPasses() throws Exception {
        FilterChain chain = mock(FilterChain.class);
        MockHttpServletResponse res = run(filter(true, () -> KEY), "/dispositivos", KEY, chain);
        assertThat(res.getStatus()).isEqualTo(200);
        Mockito.verify(chain).doFilter(Mockito.any(), Mockito.any());
    }

    @Test
    void missingKeyIs401WithoutDetails() throws Exception {
        FilterChain chain = mock(FilterChain.class);
        MockHttpServletResponse res = run(filter(true, () -> KEY), "/dispositivos", null, chain);
        assertThat(res.getStatus()).isEqualTo(401);
        assertThat(res.getContentType()).startsWith("application/problem+json");
        assertThat(res.getContentAsString()).doesNotContain(KEY).doesNotContain("X-API-Key");
        Mockito.verifyNoInteractions(chain);
    }

    @Test
    void wrongKeyIs401() throws Exception {
        FilterChain chain = mock(FilterChain.class);
        assertThat(run(filter(true, () -> KEY), "/dispositivos", KEY + "x", chain).getStatus()).isEqualTo(401);
        assertThat(run(filter(true, () -> KEY), "/dispositivos", "", chain).getStatus()).isEqualTo(401);
        Mockito.verifyNoInteractions(chain);
    }

    @Test
    void healthNeverRequiresKey() throws Exception {
        FilterChain chain = mock(FilterChain.class);
        assertThat(run(filter(true, () -> KEY), "/health", null, chain).getStatus()).isEqualTo(200);
        Mockito.verify(chain).doFilter(Mockito.any(), Mockito.any());
    }

    @Test
    void notRequiredSkipsCheck() throws Exception {
        FilterChain chain = mock(FilterChain.class);
        assertThat(run(filter(false, () -> KEY), "/dispositivos", null, chain).getStatus()).isEqualTo(200);
    }

    @Test
    void unreadableSecretIs503() throws Exception {
        ApiKeySource broken = () -> {
            throw new TokenUnavailableException("x", null);
        };
        MockHttpServletResponse res = run(filter(true, broken), "/dispositivos", KEY, mock(FilterChain.class));
        assertThat(res.getStatus()).isEqualTo(503);
        assertThat(res.getHeader("Retry-After")).isEqualTo("30");
    }

    @Test
    void comparisonIsByDigest() {
        assertThat(ApiKeyFilter.matches(KEY, KEY)).isTrue();
        assertThat(ApiKeyFilter.matches(KEY, KEY.substring(1))).isFalse();
        assertThat(ApiKeyFilter.matches("", KEY)).isFalse();
    }
}
