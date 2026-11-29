package com.gulbyte.ikizle.attempt;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.gulbyte.ikizle.daily.Daily;
import com.gulbyte.ikizle.daily.DailyProperties;
import com.gulbyte.ikizle.daily.DailyService;
import com.gulbyte.ikizle.engine.EngineClient;
import com.gulbyte.ikizle.engine.VerifyResult;

/**
 * Günlük resmî deneme (GDD 02 §1, §9).
 *
 * - Tek resmî deneme: seed ancak {@link #start} ile verilir ve deneme o an
 * "başladı" olarak kaydedilir. start tekrarlanabilir, aynı bulmacayı döner.
 * - İstemci skor göndermez, hamle dizisi gönderir. Skoru sunucu `engine
 * verify` ile hesaplar.
 * - Gönderim tekrarlanabilir: aynı dizi aynı sonucu döner (çevrimdışı
 * istemci yeniden dener). Farklı bir dizi reddedilir.
 */
@Service
public class AttemptService {

	/** Gönderilebilecek en uzun dizi. Günlük bütçeler en fazla 90 hamle. */
	static final int MAX_MOVES = 200;

	private final AttemptRepository attempts;
	private final DailyService daily;
	private final DailyProperties props;
	private final EngineClient engine;
	private final Clock clock;

	public AttemptService(AttemptRepository attempts, DailyService daily, DailyProperties props,
			EngineClient engine, Clock clock) {
		this.attempts = attempts;
		this.daily = daily;
		this.props = props;
		this.engine = engine;
		this.clock = clock;
	}

	public record Started(Daily daily, Attempt attempt) {
	}

	/** Bugünün resmî denemesini başlatır (ya da başlamış olanı döner). */
	@Transactional
	public Started start(UUID userId, LocalDate date) {
		if (!date.equals(daily.today())) {
			throw new ResponseStatusException(HttpStatus.CONFLICT, "Yalnızca bugünün bulmacası başlatılabilir");
		}
		Daily d = daily.find(date)
			.orElseThrow(() -> new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Bulmaca hazır değil"));
		attempts.startIfAbsent(userId, date, clock.instant());
		return new Started(d, attempts.find(userId, date).orElseThrow());
	}

	public record Result(Attempt attempt, AttemptRepository.Standing standing) {
	}

	@Transactional
	public Result submit(UUID userId, LocalDate date, String moves, Long durationMs) {
		Attempt a = attempts.findForUpdate(userId, date)
			.orElseThrow(() -> new ResponseStatusException(HttpStatus.CONFLICT, "Deneme başlatılmamış"));
		if (a.submitted()) {
			if (!a.moves().equals(moves)) {
				throw new ResponseStatusException(HttpStatus.CONFLICT, "Deneme zaten gönderildi");
			}
			return result(a);
		}
		Instant deadline = date.plusDays(1).atStartOfDay(clock.getZone()).toInstant().plus(props.submitGrace());
		Instant now = clock.instant();
		if (now.isAfter(deadline)) {
			throw new ResponseStatusException(HttpStatus.GONE, "Gönderim süresi doldu");
		}
		Daily d = daily.find(date).orElseThrow();
		VerifyResult r = engine.verify(d.puzzleJson(), moves);
		if (!r.valid()) {
			throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_CONTENT, "Geçersiz hamle dizisi: " + r.error());
		}
		attempts.submit(userId, date, now, moves, durationMs, r);
		return result(attempts.find(userId, date).orElseThrow());
	}

	/** Gönderilmiş denemenin sonucu ve günün sıralamasındaki yeri. */
	public Result result(Attempt a) {
		return new Result(a, attempts.standing(a.date(), a.score()));
	}

}
