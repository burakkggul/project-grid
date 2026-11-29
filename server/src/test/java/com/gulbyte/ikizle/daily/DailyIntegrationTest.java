package com.gulbyte.ikizle.daily;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.test.web.servlet.MockMvc;

import com.gulbyte.ikizle.TestcontainersConfiguration;

@SpringBootTest
@AutoConfigureMockMvc
@Import({ TestcontainersConfiguration.class, DailyIntegrationTest.FixedClock.class })
class DailyIntegrationTest {

	/** 2026-12-03 Perşembe, 21:00 UTC: günün bitmesine 3 saat var. */
	static final Instant NOW = Instant.parse("2026-12-03T21:00:00Z");

	@TestConfiguration(proxyBeanMethods = false)
	static class FixedClock {

		@Bean
		@Primary
		Clock fixedClock() {
			return Clock.fixed(NOW, ZoneOffset.UTC);
		}

	}

	@Autowired
	MockMvc mvc;

	@Autowired
	DailyService daily;

	@Autowired
	DailyRepository repo;

	@Test
	void acilistaOnDortGunIlerisiUretilir() {
		LocalDate today = LocalDate.of(2026, 12, 3);
		assertThat(repo.existingDates(today, today.plusDays(14))).hasSize(15);
		// İkinci çalıştırma bir şey üretmez, var olana dokunmaz.
		String before = repo.find(today).orElseThrow().puzzleJson();
		assertThat(daily.generateUpcoming()).isZero();
		assertThat(repo.find(today).orElseThrow().puzzleJson()).isEqualTo(before);
	}

	@Test
	void bugununBilgisiSeedsiz() throws Exception {
		mvc.perform(get("/v1/daily/today"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.date").value("2026-12-03"))
			.andExpect(jsonPath("$.puzzleNo").value(3))
			.andExpect(jsonPath("$.rule").value("stones"))
			.andExpect(jsonPath("$.size").value(4))
			.andExpect(jsonPath("$.moveBudget").value(60))
			.andExpect(jsonPath("$.secondsLeft").value(3 * 3600))
			.andExpect(jsonPath("$.seed").doesNotExist())
			.andExpect(jsonPath("$.puzzle").doesNotExist());
	}

	@Test
	void config() throws Exception {
		mvc.perform(get("/v1/config")).andExpect(status().isOk()).andExpect(jsonPath("$.minBuild").value(1));
	}

}
