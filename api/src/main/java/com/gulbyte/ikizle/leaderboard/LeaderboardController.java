package com.gulbyte.ikizle.leaderboard;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.gulbyte.ikizle.user.UserRepository;

/** Günün sıralaması (GDD 02 §3, 05 §4.2). Token ister. */
@RestController
public class LeaderboardController {

	static final int TOP = 100;
	static final int SPAN = 10;

	/** Yeni hesaplar ilk 3 gün global ilk 100'de görünmez (GDD 02 §9). */
	static final Duration NEW_ACCOUNT = Duration.ofDays(3);

	private final LeaderboardRepository repo;
	private final UserRepository users;
	private final Clock clock;

	public LeaderboardController(LeaderboardRepository repo, UserRepository users, Clock clock) {
		this.repo = repo;
		this.users = users;
		this.clock = clock;
	}

	/**
	 * @param me oyuncunun kendi satırı; oynamadıysa {@code null}
	 * @param around oyuncunun etrafı (±10); oynamadıysa boş
	 */
	public record Leaderboard(LocalDate date, String scope, String country, int players, LeaderboardEntry me,
			List<LeaderboardEntry> top, List<LeaderboardEntry> around) {
	}

	/**
	 * @param scope {@code global} ya da {@code country} (oyuncunun ülkesi).
	 * Arkadaşlar meydan okuma ile birlikte gelecek.
	 */
	@GetMapping("/api/v1/leaderboard/{date}")
	public Leaderboard leaderboard(@AuthenticationPrincipal Jwt jwt,
			@PathVariable @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
			@RequestParam(defaultValue = "global") String scope) {
		UUID me = UUID.fromString(jwt.getSubject());
		String country = switch (scope) {
			case "global" -> null;
			case "country" -> users.find(me)
				.map(u -> u.country())
				.orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Oyuncunun ülkesi yok"));
			default -> throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "scope: global ya da country");
		};
		List<LeaderboardEntry> top = repo.top(date, country, me, TOP, clock.instant().minus(NEW_ACCOUNT));
		List<LeaderboardEntry> around = repo.around(date, country, me, SPAN);
		LeaderboardEntry mine = around.stream().filter(LeaderboardEntry::me).findFirst().orElse(null);
		return new Leaderboard(date, scope, country, repo.players(date, country), mine, top, around);
	}

}
