package com.gulbyte.ikizle;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.concurrent.atomic.AtomicReference;

import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Primary;

/**
 * Testlerin ortak saati: elle ilerletilir. Başlangıç 2026-12-03 Perşembe
 * 21:00 UTC (günün bitmesine 3 saat). Bütün entegrasyon testleri bunu ve
 * {@link TestcontainersConfiguration}'ı kullanır, böylece Spring bağlamı ve
 * konteynerler paylaşılır.
 */
@TestConfiguration(proxyBeanMethods = false)
public class TestClock {

	public static final Instant START = Instant.parse("2026-12-03T21:00:00Z");

	public static class MutableClock extends Clock {

		private final AtomicReference<Instant> now = new AtomicReference<>(START);

		@Override
		public ZoneId getZone() {
			return ZoneOffset.UTC;
		}

		@Override
		public Clock withZone(ZoneId zone) {
			throw new UnsupportedOperationException();
		}

		@Override
		public Instant instant() {
			return now.get();
		}

		public void set(Instant instant) {
			now.set(instant);
		}

		public void advance(Duration d) {
			now.updateAndGet(i -> i.plus(d));
		}

	}

	@Bean
	@Primary
	MutableClock testClock() {
		return new MutableClock();
	}

}
