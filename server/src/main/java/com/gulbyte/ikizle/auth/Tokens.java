package com.gulbyte.ikizle.auth;

import java.util.UUID;

/** Giriş ve yenileme yanıtı. */
public record Tokens(String accessToken, String refreshToken, long expiresIn, UserInfo user) {

	public record UserInfo(UUID id, String displayName, String country) {
	}

}
