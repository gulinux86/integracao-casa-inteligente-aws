package io.casainteligente.integration.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "token")
public record TokenProperties(Source source, String secretId, Duration cacheTtl, String envVariable) {

    public enum Source { AWS, ENV }

    public TokenProperties {
        source = source == null ? Source.AWS : source;
        cacheTtl = cacheTtl == null ? Duration.ofSeconds(300) : cacheTtl;
        envVariable = envVariable == null || envVariable.isBlank() ? "PARTNER_TOKEN" : envVariable;
    }
}
