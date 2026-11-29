package com.gulbyte.ikizle.auth;

import java.time.Clock;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtIssuerValidator;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.HttpStatusEntryPoint;

import com.nimbusds.jose.jwk.source.ImmutableSecret;

/**
 * Kendi JWT'lerimiz (HS256), oturumsuz. Herkese açık uçlar dışında her istek
 * {@code Authorization: Bearer <erişim token'ı>} ister (GDD 05 §4.1).
 */
@Configuration
public class SecurityConfig {

	@Bean
	SecurityFilterChain api(HttpSecurity http) throws Exception {
		return http.csrf(c -> c.disable())
			.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
			.authorizeHttpRequests(a -> a
				.requestMatchers(HttpMethod.GET, "/api/v1/config", "/api/v1/daily/today", "/api/health/**",
						"/api/health")
				.permitAll()
				.requestMatchers(HttpMethod.POST, "/api/v1/auth/anonymous", "/api/v1/auth/refresh")
				.permitAll()
				.requestMatchers("/error")
				.permitAll()
				.anyRequest()
				.authenticated())
			.oauth2ResourceServer(o -> o.jwt(j -> {
			}).authenticationEntryPoint(new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED)))
			.exceptionHandling(e -> e.authenticationEntryPoint(new HttpStatusEntryPoint(HttpStatus.UNAUTHORIZED)))
			.build();
	}

	@Bean
	JwtEncoder jwtEncoder(AuthProperties props) {
		return new NimbusJwtEncoder(new ImmutableSecret<>(props.key()));
	}

	@Bean
	JwtDecoder jwtDecoder(AuthProperties props, Clock clock) {
		NimbusJwtDecoder decoder = NimbusJwtDecoder.withSecretKey(props.key()).macAlgorithm(MacAlgorithm.HS256).build();
		JwtTimestampValidator time = new JwtTimestampValidator();
		time.setClock(clock);
		decoder.setJwtValidator(
				new DelegatingOAuth2TokenValidator<>(time, new JwtIssuerValidator(AuthProperties.ISSUER)));
		return decoder;
	}

}
