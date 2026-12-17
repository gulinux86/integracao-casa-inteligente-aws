package io.casainteligente.integration.security;

import io.casainteligente.integration.config.ApiKeyProperties;
import io.casainteligente.integration.token.TokenUnavailableException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpHeaders;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Requires a valid API key on /dispositivos (never on /health, which the ALB calls without it).
 * The comparison hashes both values and uses MessageDigest.isEqual, so its duration does not
 * depend on how many leading characters match. Failures return a bare 401 problem.
 */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 10)
public class ApiKeyFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(ApiKeyFilter.class);
    private static final String PROTECTED_PATH = "/dispositivos";

    private final ApiKeyProperties props;
    private final ObjectProvider<ApiKeySource> source;

    public ApiKeyFilter(ApiKeyProperties props, ObjectProvider<ApiKeySource> source) {
        this.props = props;
        this.source = source;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !props.required() || !request.getRequestURI().startsWith(PROTECTED_PATH);
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String provided = request.getHeader(props.header());
        String expected;
        try {
            expected = source.getObject().expectedKey();
        } catch (TokenUnavailableException e) {
            write(response, 503, "credential-unavailable", "Credencial indisponível",
                    "O serviço não conseguiu ler a própria configuração de autenticação.");
            response.setHeader(HttpHeaders.RETRY_AFTER, "30");
            return;
        }
        if (provided == null || !matches(provided, expected)) {
            log.atWarn().addKeyValue("event", "client_unauthorized")
                    .addKeyValue("reason", provided == null ? "missing" : "invalid")
                    .log("request rejected: invalid or missing API key");
            write(response, 401, "unauthorized", "Não autorizado", "Credencial ausente ou inválida.");
            return;
        }
        chain.doFilter(request, response);
    }

    static boolean matches(String provided, String expected) {
        return MessageDigest.isEqual(sha256(provided), sha256(expected));
    }

    private static byte[] sha256(String value) {
        try {
            return MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 not available", e);
        }
    }

    private static void write(HttpServletResponse response, int status, String type, String title, String detail)
            throws IOException {
        response.setStatus(status);
        response.setContentType("application/problem+json");
        response.setCharacterEncoding("UTF-8");
        response.getWriter().write("{\"type\":\"urn:casa-inteligente:problem:" + type + "\",\"title\":\"" + title
                + "\",\"status\":" + status + ",\"detail\":\"" + detail + "\"}");
    }
}
