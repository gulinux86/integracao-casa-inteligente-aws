package io.casainteligente.integration.config;

import io.casainteligente.integration.token.EnvTokenProvider;
import io.casainteligente.integration.token.SecretsManagerTokenProvider;
import io.casainteligente.integration.token.TokenProvider;
import java.net.http.HttpClient;
import java.time.Clock;
import java.util.Arrays;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;
import software.amazon.awssdk.http.urlconnection.UrlConnectionHttpClient;
import software.amazon.awssdk.services.secretsmanager.SecretsManagerClient;

@Configuration(proxyBeanMethods = false)
public class AppConfig {

    @Bean
    Clock clock() {
        return Clock.systemUTC();
    }

    @Bean
    RestClient partnerRestClient(PartnerProperties props) {
        HttpClient http = HttpClient.newBuilder()
                .connectTimeout(props.connectTimeout())
                .followRedirects(HttpClient.Redirect.NEVER)
                .build();
        JdkClientHttpRequestFactory factory = new JdkClientHttpRequestFactory(http);
        factory.setReadTimeout(props.readTimeout());
        return RestClient.builder().requestFactory(factory).build();
    }

    @Bean
    TokenProvider tokenProvider(TokenProperties props, Environment env, Clock clock) {
        if (props.source() == TokenProperties.Source.ENV) {
            boolean local = Arrays.asList(env.getActiveProfiles()).contains("local");
            if (!local) {
                throw new IllegalStateException(
                        "token.source=env is only allowed with the 'local' profile; use Secrets Manager");
            }
            return new EnvTokenProvider(System.getenv(props.envVariable()));
        }
        if (props.secretId() == null || props.secretId().isBlank()) {
            throw new IllegalStateException("TOKEN_SECRET_ID is required when token.source=aws");
        }
        // Default credential chain: on ECS this resolves the task role.
        SecretsManagerClient client = SecretsManagerClient.builder()
                .httpClientBuilder(UrlConnectionHttpClient.builder())
                .build();
        return new SecretsManagerTokenProvider(
                id -> client.getSecretValue(r -> r.secretId(id)).secretString(),
                props.secretId(), props.cacheTtl(), clock);
    }
}
