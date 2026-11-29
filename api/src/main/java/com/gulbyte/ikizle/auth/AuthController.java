package com.gulbyte.ikizle.auth;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** Giriş uçları (GDD 05 §4.2). Herkese açık. */
@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

	private final AuthService auth;

	public AuthController(AuthService auth) {
		this.auth = auth;
	}

	/**
	 * @param installId uygulamanın ilk açılışta ürettiği rastgele kimlik
	 * (ör. UUID). Cihazda saklanır, hesabın anahtarıdır.
	 * @param country cihaz bölgesi, ISO 3166-1 alfa-2 (ör. TR). İsteğe bağlı.
	 * @param lang varsayılan görünen adın dili (tr / en). İsteğe bağlı.
	 * @param integrityToken Play Integrity token'ı. Şimdilik doğrulanmıyor
	 * (M4'te açılacak).
	 */
	public record AnonymousRequest(@NotBlank @Size(min = 16, max = 128) String installId,
			@Pattern(regexp = "[A-Z]{2}") String country, @Pattern(regexp = "[a-z]{2}") String lang,
			String integrityToken) {
	}

	public record RefreshRequest(@NotBlank @Size(max = 128) String refreshToken) {
	}

	@PostMapping("/anonymous")
	public Tokens anonymous(@Valid @RequestBody AnonymousRequest req) {
		return auth.anonymous(req.installId(), req.country(), req.lang());
	}

	@PostMapping("/refresh")
	public Tokens refresh(@Valid @RequestBody RefreshRequest req) {
		return auth.refresh(req.refreshToken());
	}

	@ExceptionHandler(AuthService.InvalidRefreshToken.class)
	@ResponseStatus(HttpStatus.UNAUTHORIZED)
	void invalidRefresh() {
	}

}
