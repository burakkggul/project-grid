package com.gulbyte.ikizle.attempt;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import com.gulbyte.ikizle.TestClock;
import com.gulbyte.ikizle.TestcontainersConfiguration;
import com.gulbyte.ikizle.engine.EngineClient;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Her test kendi gününde oynar (saat o güne alınır), böylece sıralama
 * sayıları başka testlerin denemeleriyle karışmaz.
 */
@SpringBootTest
@AutoConfigureMockMvc
@Import({ TestcontainersConfiguration.class, TestClock.class })
class AttemptIntegrationTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	JsonMapper json;

	@Autowired
	EngineClient engine;

	@Autowired
	TestClock.MutableClock clock;

	@BeforeEach
	void resetClock() {
		clock.set(TestClock.START);
	}

	private String signIn() throws Exception {
		return signIn(UUID.randomUUID().toString());
	}

	private String signIn(String installId) throws Exception {
		String body = mvc
			.perform(post("/api/v1/auth/anonymous").contentType(MediaType.APPLICATION_JSON)
				.content("{\"installId\":\"" + installId + "\"}"))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return json.readTree(body).get("accessToken").asString();
	}

	private ResultActions start(String token, String date) throws Exception {
		return mvc.perform(post("/api/v1/daily/" + date + "/start").header("Authorization", "Bearer " + token));
	}

	private JsonNode startOk(String token, String date) throws Exception {
		return json.readTree(start(token, date).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
	}

	private ResultActions submit(String token, String date, String moves) throws Exception {
		return mvc.perform(post("/api/v1/daily/" + date + "/submit").header("Authorization", "Bearer " + token)
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"moves\":\"" + moves + "\",\"durationMs\":12345}"));
	}

	private JsonNode submitOk(String token, String date, String moves) throws Exception {
		return json.readTree(submit(token, date, moves).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
	}

	/** Motoru deneyerek {@code n} geçerli hamlelik bir dizi kurar. */
	private String validMoves(JsonNode puzzle, int n, String preference) {
		String p = json.writeValueAsString(puzzle);
		StringBuilder moves = new StringBuilder();
		for (int i = 0; i < n; i++) {
			boolean moved = false;
			for (char c : preference.toCharArray()) {
				if (engine.verify(p, moves.toString() + c).valid()) {
					moves.append(c);
					moved = true;
					break;
				}
			}
			if (!moved) {
				break;
			}
		}
		return moves.toString();
	}

	@Test
	void tokenIster() throws Exception {
		mvc.perform(post("/api/v1/daily/2026-12-03/start")).andExpect(status().isUnauthorized());
	}

	@Test
	void yalnizcaBugunBaslatilir() throws Exception {
		String t = signIn();
		start(t, "2026-12-04").andExpect(status().isConflict());
		start(t, "2026-12-02").andExpect(status().isConflict());
	}

	@Test
	void baslatSeedVerirTekrarlaninca() throws Exception {
		String t = signIn();
		JsonNode first = startOk(t, "2026-12-03");
		assertThat(first.get("puzzleNo").asInt()).isEqualTo(3);
		assertThat(first.get("rule").asString()).isEqualTo("stones");
		assertThat(first.get("puzzle").get("seed").isNumber()).isTrue();
		assertThat(first.get("result").isNull()).isTrue();
		clock.advance(java.time.Duration.ofMinutes(5));
		JsonNode again = startOk(t, "2026-12-03");
		assertThat(again.get("startedAt")).isEqualTo(first.get("startedAt"));
		assertThat(again.get("puzzle")).isEqualTo(first.get("puzzle"));
	}

	@Test
	void baslamadanGonderilemez() throws Exception {
		submit(signIn(), "2026-12-03", "L").andExpect(status().isConflict());
	}

	@Test
	void gonderimSkoruSunucuHesaplar() throws Exception {
		clock.set(Instant.parse("2026-12-04T10:00:00Z"));
		String t = signIn();
		JsonNode puzzle = startOk(t, "2026-12-04").get("puzzle");
		String moves = validMoves(puzzle, 12, "LDRU");
		var expected = engine.verify(json.writeValueAsString(puzzle), moves);

		JsonNode r = submitOk(t, "2026-12-04", moves);
		assertThat(r.get("score").asInt()).isEqualTo(expected.score());
		assertThat(r.get("movesUsed").asInt()).isEqualTo(moves.length());
		assertThat(r.get("finished").asBoolean()).isFalse();
		assertThat(r.get("rank").asInt()).isEqualTo(1);
		assertThat(r.get("players").asInt()).isEqualTo(1);
		assertThat(r.get("betterThan").isNull()).isTrue();

		// Aynı dizi tekrar: aynı sonuç (çevrimdışı yeniden deneme).
		assertThat(submitOk(t, "2026-12-04", moves)).isEqualTo(r);
		// Farklı dizi: reddedilir.
		submit(t, "2026-12-04", moves.substring(1)).andExpect(status().isConflict());
		// start artık sonucu da döner.
		assertThat(startOk(t, "2026-12-04").get("result")).isEqualTo(r);
	}

	@Test
	void gecersizDiziler() throws Exception {
		String t = signIn();
		JsonNode puzzle = startOk(t, "2026-12-03").get("puzzle");
		// Biçim hatası: 400.
		submit(t, "2026-12-03", "LXR").andExpect(status().isBadRequest());
		submit(t, "2026-12-03", "L".repeat(201)).andExpect(status().isBadRequest());
		// Kurallara göre oynanamaz bir hamle: 422, deneme açık kalır. Sola
		// kaydırmaya devam edildikçe tahta sola yaslanır ve sol geçersizleşir.
		String moves = validMoves(puzzle, 30, "L");
		String bad = moves + "L";
		submit(t, "2026-12-03", bad).andExpect(status().isUnprocessableContent());
		submitOk(t, "2026-12-03", moves);
	}

	@Test
	void siralamaVeYuzdelik() throws Exception {
		clock.set(Instant.parse("2026-12-05T08:00:00Z"));
		List<Integer> scores = new ArrayList<>();
		List<JsonNode> results = new ArrayList<>();
		for (int n : new int[] { 2, 8, 20 }) {
			String t = signIn();
			JsonNode puzzle = startOk(t, "2026-12-05").get("puzzle");
			JsonNode r = submitOk(t, "2026-12-05", validMoves(puzzle, n, "LDRU"));
			scores.add(r.get("score").asInt());
			results.add(r);
		}
		// Sıralama, son gönderim anındaki duruma göre: son oyuncuyu kontrol et.
		JsonNode last = results.getLast();
		int mine = scores.getLast();
		long higher = scores.stream().filter(s -> s > mine).count();
		long lower = scores.stream().filter(s -> s < mine).count();
		assertThat(last.get("players").asInt()).isEqualTo(3);
		assertThat(last.get("rank").asInt()).isEqualTo(higher + 1);
		assertThat(last.get("betterThan").asInt()).isEqualTo((int) (100 * lower / 2));
	}

	@Test
	void gunBittiktenSonraEkSure() throws Exception {
		clock.set(Instant.parse("2026-12-06T23:00:00Z"));
		String early = UUID.randomUUID().toString();
		String late = UUID.randomUUID().toString();
		String movesEarly = validMoves(startOk(signIn(early), "2026-12-06").get("puzzle"), 4, "LDRU");
		String movesLate = validMoves(startOk(signIn(late), "2026-12-06").get("puzzle"), 4, "LDRU");
		// Ertesi günün sonuna kadar kabul (24 saat ek süre). Erişim token'ının
		// süresi dolduğu için yeniden giriş yapılır, hesap aynı.
		clock.set(Instant.parse("2026-12-07T23:59:00Z"));
		submitOk(signIn(early), "2026-12-06", movesEarly);
		clock.set(Instant.parse("2026-12-08T00:00:01Z"));
		submit(signIn(late), "2026-12-06", movesLate).andExpect(status().isGone());
	}

}
