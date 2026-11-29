package com.gulbyte.ikizle.user;

import java.time.Instant;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.gulbyte.ikizle.streak.Streak;
import com.gulbyte.ikizle.streak.StreakService;

/** Oturum açmış oyuncunun profili (GDD 05 §4.2). */
@RestController
@RequestMapping("/api/v1/me")
public class MeController {

	private final UserRepository users;
	private final StreakService streaks;

	public MeController(UserRepository users, StreakService streaks) {
		this.users = users;
		this.streaks = streaks;
	}

	public record Me(UUID id, String displayName, String country, Instant createdAt, Streak streak) {
	}

	@GetMapping
	public Me me(@AuthenticationPrincipal Jwt jwt) {
		User u = users.find(userId(jwt))
			// Hesap silinmiş ama erişim token'ının süresi dolmamış.
			.orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Hesap yok"));
		return new Me(u.id(), u.displayName(), u.country(), u.createdAt(), streaks.of(u.id()));
	}

	/**
	 * Hesabı ve bütün verisini kalıcı olarak siler (Play kuralı, KVKK). Geri
	 * alınamaz. Uygulama ardından yerel token'ları siler.
	 */
	@DeleteMapping
	public ResponseEntity<Void> delete(@AuthenticationPrincipal Jwt jwt) {
		users.delete(userId(jwt));
		return ResponseEntity.noContent().build();
	}

	static UUID userId(Jwt jwt) {
		return UUID.fromString(jwt.getSubject());
	}

}
