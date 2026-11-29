package com.gulbyte.ikizle.auth;

import java.time.Duration;
import java.util.Base64;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * Token ayarları.
 *
 * @param jwtSecret HMAC anahtarı, base64, en az 32 bayt. Ortam değişkeni
 * {@code IKIZLE_AUTH_JWT_SECRET}. Değişirse herkesin erişim token'ı geçersiz
 * olur, yenileme token'ları çalışmaya devam eder.
 * @param accessTtl erişim token'ının ömrü
 * @param refreshTtl yenileme token'ının ömrü
 */
@ConfigurationProperties("ikizle.auth")
public record AuthProperties(String jwtSecret, Duration accessTtl, Duration refreshTtl) {

	public static final String ISSUER = "ikizle";

	public AuthProperties {
		if (jwtSecret == null || jwtSecret.isBlank()) {
			throw new IllegalStateException("ikizle.auth.jwt-secret (IKIZLE_AUTH_JWT_SECRET) gerekli");
		}
		if (Base64.getDecoder().decode(jwtSecret).length < 32) {
			throw new IllegalStateException("ikizle.auth.jwt-secret en az 32 bayt olmalı (base64)");
		}
	}

	public SecretKey key() {
		return new SecretKeySpec(Base64.getDecoder().decode(jwtSecret), "HmacSHA256");
	}

}
