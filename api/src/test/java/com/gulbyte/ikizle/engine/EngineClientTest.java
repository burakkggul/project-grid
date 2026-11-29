package com.gulbyte.ikizle.engine;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.nio.file.Path;
import java.time.Duration;
import java.time.LocalDate;

import org.junit.jupiter.api.Test;

import tools.jackson.databind.json.JsonMapper;

/** Gerçek `engine` programıyla (Gradle `compileEngine` derler). */
class EngineClientTest {

	private final JsonMapper json = JsonMapper.builder().build();

	private EngineClient client(Path path) {
		return new EngineClient(new EngineProperties(path, Duration.ofSeconds(5), Duration.ofSeconds(60), 2, 3), json);
	}

	private final EngineClient engine = client(Path.of(System.getProperty("ikizle.engine.path")));

	@Test
	void generateKuraliTakvimdenAlir() {
		// 2026-12-03 Perşembe: Taşlar.
		GeneratedDaily d = engine.generate(LocalDate.of(2026, 12, 3), 9);
		assertThat(d.rule()).isEqualTo("stones");
		assertThat(json.readTree(d.puzzleJson()).get("rules").get(0).asString()).isEqualTo("stones");
		assertThat(d.reference()).isPositive();
		assertThat(d.attempts()).isPositive();
	}

	@Test
	void verifyGecerliDizi() {
		String puzzle = engine.generate(LocalDate.of(2026, 12, 1), 42).puzzleJson();
		VerifyResult r = engine.verify(puzzle, "LURDLURD");
		assertThat(r.valid()).isTrue();
		assertThat(r.movesUsed()).isEqualTo(8);
		assertThat(r.finished()).isFalse();
	}

	@Test
	void verifyGecersizDizi() {
		String puzzle = engine.generate(LocalDate.of(2026, 12, 1), 42).puzzleJson();
		// Oyun kurallarında olmayan bir harf: geçersiz hamle.
		VerifyResult r = engine.verify(puzzle, "LX");
		assertThat(r.valid()).isFalse();
		assertThat(r.error()).isNotBlank();
	}

	@Test
	void verifyHataliGirdi() {
		assertThatThrownBy(() -> engine.verify("{\"seed\":1,\"rulesetVersion\":99}", "L"))
			.isInstanceOf(EngineException.class);
	}

	@Test
	void programYoksaAnlasilirHata() {
		assertThatThrownBy(() -> client(Path.of("/yok/engine")).generate(LocalDate.of(2026, 12, 1), 1))
			.isInstanceOf(EngineException.class)
			.hasMessageContaining("çalıştırılamadı");
	}

}
