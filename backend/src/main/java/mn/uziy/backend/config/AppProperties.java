package mn.uziy.backend.config;

import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Typed {@code uziy.*} configuration. Registered via
 * {@code @EnableConfigurationProperties(AppProperties.class)} on SecurityConfig.
 */
@ConfigurationProperties(prefix = "uziy")
public record AppProperties(
        @DefaultValue Jwt jwt,
        @DefaultValue Cors cors,
        @DefaultValue Push push,
        @DefaultValue ConsoleLogin consoleLogin) {

    /** JWT signing secret and token lifetime. */
    public record Jwt(@DefaultValue("") String secret, @DefaultValue("24") long ttlHours) {
        public Jwt {
            if (secret == null) {
                secret = "";
            }
        }
    }

    /** Allowed CORS origins. */
    public record Cors(List<String> allowedOrigins) {
        public Cors {
            allowedOrigins = allowedOrigins == null ? List.of() : List.copyOf(allowedOrigins);
        }
    }

    /**
     * Push notifications. {@code enabled = false} (default) → a logging sender is used and no
     * Firebase credentials are needed; {@code true} → Firebase Cloud Messaging with the
     * service-account JSON at {@code credentialsPath}.
     */
    public record Push(@DefaultValue("false") boolean enabled, @DefaultValue("") String credentialsPath) {
        public Push {
            if (credentialsPath == null) {
                credentialsPath = "";
            }
        }
    }

    /**
     * {@code phoneCheck = false} (default; owner, 2026-10-26) → admins and companies sign in with the password
     * alone. {@code true} → on a browser the server does not know they must also text a code from the account's
     * phone ({@code POST /auth/login/verify}), and the proved browser is remembered for 30 days.
     */
    public record ConsoleLogin(@DefaultValue("false") boolean phoneCheck) {
    }
}
