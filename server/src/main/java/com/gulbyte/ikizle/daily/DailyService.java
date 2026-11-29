package com.gulbyte.ikizle.daily;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.HashSet;
import java.util.Optional;
import java.util.Set;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import com.gulbyte.ikizle.engine.EngineClient;
import com.gulbyte.ikizle.engine.GeneratedDaily;

/** Günlük bulmacaların üretimi ve sorgulanması (GDD 02 §1–2). */
@Service
public class DailyService {

	private static final Logger log = LoggerFactory.getLogger(DailyService.class);

	private final DailyRepository repo;
	private final EngineClient engine;
	private final DailyProperties props;
	private final Clock clock;
	private final SecureRandom random = new SecureRandom();

	public DailyService(DailyRepository repo, EngineClient engine, DailyProperties props, Clock clock) {
		this.repo = repo;
		this.engine = engine;
		this.props = props;
		this.clock = clock;
	}

	/** Bugünün UTC günü (gün sınırı 00:00 UTC). */
	public LocalDate today() {
		return LocalDate.now(clock);
	}

	/** Bugünün UTC gününün bitmesine kalan süre. */
	public Duration timeLeftToday() {
		return Duration.between(clock.instant(), today().plusDays(1).atStartOfDay(clock.getZone()).toInstant());
	}

	public int puzzleNo(LocalDate date) {
		return (int) ChronoUnit.DAYS.between(props.epoch(), date) + 1;
	}

	public Optional<Daily> find(LocalDate date) {
		return repo.find(date);
	}

	/**
	 * Bugün ve önümüzdeki {@code daysAhead} gün için eksik bulmacaları üretir.
	 * Sunucu açılınca ve her saat çalışır; üretilmiş günlere dokunmaz.
	 *
	 * @return üretilen gün sayısı
	 */
	@EventListener(ApplicationReadyEvent.class)
	@Scheduled(cron = "0 5 * * * *", zone = "UTC")
	public int generateUpcoming() {
		LocalDate from = today();
		if (from.isBefore(props.epoch())) {
			from = props.epoch();
		}
		LocalDate to = today().plusDays(props.daysAhead());
		Set<LocalDate> existing = new HashSet<>(repo.existingDates(from, to));
		int made = 0;
		for (LocalDate d = from; !d.isAfter(to); d = d.plusDays(1)) {
			if (existing.contains(d)) {
				continue;
			}
			long seed = random.nextLong(0x1_0000_0000L);
			GeneratedDaily g = engine.generate(d, seed);
			repo.insertIfAbsent(new Daily(d, puzzleNo(d), g.rule(), g.puzzleJson()));
			if (!g.accepted()) {
				log.warn("{} için banda giren bulmaca bulunamadı, en yakını seçildi: medyan {} / referans {} ({} deneme)",
						d, g.botMedian(), g.reference(), g.attempts());
			}
			made++;
		}
		if (made > 0) {
			log.info("{} günlük bulmaca üretildi ({} – {})", made, from, to);
		}
		return made;
	}

}
