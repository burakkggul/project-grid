package com.gulbyte.ikizle.attempt;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.gulbyte.ikizle.daily.Daily;
import com.gulbyte.ikizle.streak.Streak;
import com.gulbyte.ikizle.streak.StreakService;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Resmî deneme uçları (GDD 05 §4.2). Token ister. */
@RestController
@RequestMapping("/api/v1/daily/{date}")
public class AttemptController {

	private final AttemptService service;
	private final StreakService streaks;
	private final JsonMapper json;

	public AttemptController(AttemptService service, StreakService streaks, JsonMapper json) {
		this.service = service;
		this.streaks = streaks;
		this.json = json;
	}

	/**
	 * @param puzzle tam bulmaca tanımı, seed dahil (core Puzzle.fromJson)
	 * @param result deneme gönderilmişse sonucu, değilse {@code null}
	 */
	public record StartResponse(LocalDate date, int puzzleNo, String rule, JsonNode puzzle, Instant startedAt,
			SubmitResponse result) {
	}

	/**
	 * @param rank 1'den başlar; eşit skorlar aynı sırayı paylaşır
	 * @param betterThan oyuncuların yüzde kaçından iyi (tek oyuncuysa {@code null})
	 * @param streak bu gönderimden sonraki seri
	 */
	public record SubmitResponse(int score, int maxTile, int movesUsed, int stonesBroken, boolean finished,
			int rank, int players, Integer betterThan, Streak streak) {
	}

	public record SubmitRequest(@NotNull @Pattern(regexp = "[LRUD]{0," + AttemptService.MAX_MOVES + "}") String moves,
			@PositiveOrZero Long durationMs) {
	}

	@PostMapping("/start")
	public StartResponse start(@AuthenticationPrincipal Jwt jwt,
			@PathVariable @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date) {
		AttemptService.Started s = service.start(userId(jwt), date);
		Daily d = s.daily();
		SubmitResponse result = s.attempt().submitted()
				? response(service.result(s.attempt())) : null;
		return new StartResponse(d.date(), d.puzzleNo(), d.rule(), json.readTree(d.puzzleJson()),
				s.attempt().startedAt(), result);
	}

	@PostMapping("/submit")
	public SubmitResponse submit(@AuthenticationPrincipal Jwt jwt,
			@PathVariable @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate date,
			@Valid @RequestBody SubmitRequest req) {
		return response(service.submit(userId(jwt), date, req.moves(), req.durationMs()));
	}

	private SubmitResponse response(AttemptService.Result r) {
		Attempt a = r.attempt();
		AttemptRepository.Standing s = r.standing();
		Integer betterThan = s.players() > 1 ? 100 * s.lower() / (s.players() - 1) : null;
		return new SubmitResponse(a.score(), a.maxTile(), a.movesUsed(), a.stonesBroken(), a.finished(),
				s.higher() + 1, s.players(), betterThan, streaks.of(a.userId()));
	}

	private static UUID userId(Jwt jwt) {
		return UUID.fromString(jwt.getSubject());
	}

}
