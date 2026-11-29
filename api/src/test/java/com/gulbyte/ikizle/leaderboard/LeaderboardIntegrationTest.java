package com.gulbyte.ikizle.leaderboard;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import com.gulbyte.ikizle.TestClock;
import com.gulbyte.ikizle.TestcontainersConfiguration;
import com.gulbyte.ikizle.engine.EngineClient;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Kendi günlerinde oynar (9–11 Aralık), diğer testlerle karışmaz. */
@SpringBootTest
@AutoConfigureMockMvc
@Import({ TestcontainersConfiguration.class, TestClock.class })
class LeaderboardIntegrationTest {

	@Autowired
	MockMvc mvc;

	@Autowired
	JsonMapper json;

	@Autowired
	EngineClient engine;

	@Autowired
	TestClock.MutableClock clock;

	private String signIn(String installId, String country) throws Exception {
		String c = country == null ? "" : ",\"country\":\"" + country + "\"";
		String body = mvc
			.perform(post("/api/v1/auth/anonymous").contentType(MediaType.APPLICATION_JSON)
				.content("{\"installId\":\"" + installId + "\"" + c + "}"))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return json.readTree(body).get("accessToken").asString();
	}

	private JsonNode postJson(String token, String path, String body) throws Exception {
		var req = post(path).header("Authorization", "Bearer " + token);
		if (body != null) {
			req = req.contentType(MediaType.APPLICATION_JSON).content(body);
		}
		return json.readTree(mvc.perform(req).andExpect(status().isOk()).andReturn().getResponse().getContentAsString());
	}

	private JsonNode getJson(String token, String path) throws Exception {
		return json.readTree(mvc.perform(get(path).header("Authorization", "Bearer " + token))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString());
	}

	/** Bugünü başlatır, {@code n} geçerli hamle oynar, gönderir. */
	private JsonNode play(String token, String date, int n) throws Exception {
		JsonNode puzzle = postJson(token, "/api/v1/daily/" + date + "/start", null).get("puzzle");
		String p = json.writeValueAsString(puzzle);
		StringBuilder moves = new StringBuilder();
		for (int i = 0; i < n; i++) {
			for (char c : "LDRU".toCharArray()) {
				if (engine.verify(p, moves.toString() + c).valid()) {
					moves.append(c);
					break;
				}
			}
		}
		return postJson(token, "/api/v1/daily/" + date + "/submit", "{\"moves\":\"" + moves + "\"}");
	}

	private record Player(String install, String country, int moves) {
	}

	@Test
	void globalVeUlkeSiralamasi() throws Exception {
		// Hesaplar 3 Aralık'ta açılır; 9 Aralık'ta "yeni hesap" değiller.
		clock.set(TestClock.START);
		List<Player> old = List.of(new Player(UUID.randomUUID().toString(), "TR", 3),
				new Player(UUID.randomUUID().toString(), "TR", 10),
				new Player(UUID.randomUUID().toString(), "DE", 18),
				new Player(UUID.randomUUID().toString(), null, 25));
		for (Player p : old) {
			signIn(p.install(), p.country());
		}
		clock.set(Instant.parse("2026-12-09T12:00:00Z"));
		List<Integer> scores = new ArrayList<>();
		for (Player p : old) {
			scores.add(play(signIn(p.install(), p.country()), "2026-12-09", p.moves()).get("score").asInt());
		}
		// Bugün açılan hesap: global listede görünmez, kendisi görür.
		String fresh = signIn(UUID.randomUUID().toString(), "TR");
		int freshScore = play(fresh, "2026-12-09", 30).get("score").asInt();

		String me = signIn(old.getFirst().install(), "TR");
		JsonNode lb = getJson(me, "/api/v1/leaderboard/2026-12-09");
		assertThat(lb.get("players").asInt()).isEqualTo(5);
		assertThat(lb.get("top")).hasSize(4);
		for (JsonNode e : lb.get("top")) {
			int s = e.get("score").asInt();
			long higher = scores.stream().filter(x -> x > s).count() + (freshScore > s ? 1 : 0);
			assertThat(e.get("rank").asInt()).isEqualTo(higher + 1);
		}
		assertThat(lb.get("me").get("me").asBoolean()).isTrue();
		assertThat(lb.get("me").get("score").asInt()).isEqualTo(scores.getFirst());
		assertThat(lb.get("around")).hasSize(5);

		JsonNode freshView = getJson(fresh, "/api/v1/leaderboard/2026-12-09");
		assertThat(freshView.get("top")).hasSize(5);

		JsonNode tr = getJson(me, "/api/v1/leaderboard/2026-12-09?scope=country");
		assertThat(tr.get("country").asString()).isEqualTo("TR");
		assertThat(tr.get("players").asInt()).isEqualTo(3);
		for (JsonNode e : tr.get("around")) {
			assertThat(e.get("country").asString()).isEqualTo("TR");
		}
	}

	@Test
	void oynamayanOyuncununSatiriYok() throws Exception {
		clock.set(Instant.parse("2026-12-09T12:00:00Z"));
		JsonNode lb = getJson(signIn(UUID.randomUUID().toString(), "TR"), "/api/v1/leaderboard/2026-12-09");
		assertThat(lb.get("me").isNull()).isTrue();
		assertThat(lb.get("around")).isEmpty();
	}

	@Test
	void hataliKapsam() throws Exception {
		clock.set(Instant.parse("2026-12-09T12:00:00Z"));
		String noCountry = signIn(UUID.randomUUID().toString(), null);
		mvc.perform(get("/api/v1/leaderboard/2026-12-09?scope=country").header("Authorization", "Bearer " + noCountry))
			.andExpect(status().isBadRequest());
		mvc.perform(get("/api/v1/leaderboard/2026-12-09?scope=friends").header("Authorization", "Bearer " + noCountry))
			.andExpect(status().isBadRequest());
		mvc.perform(get("/api/v1/leaderboard/2026-12-09")).andExpect(status().isUnauthorized());
	}

	@Test
	void seriGonderimdeVeProfilde() throws Exception {
		String install = UUID.randomUUID().toString();
		clock.set(Instant.parse("2026-12-10T12:00:00Z"));
		assertThat(play(signIn(install, "TR"), "2026-12-10", 2).get("streak").get("current").asInt()).isEqualTo(1);
		clock.set(Instant.parse("2026-12-11T12:00:00Z"));
		String t = signIn(install, "TR");
		JsonNode s = play(t, "2026-12-11", 2).get("streak");
		assertThat(s.get("current").asInt()).isEqualTo(2);
		assertThat(s.get("best").asInt()).isEqualTo(2);
		assertThat(getJson(t, "/api/v1/me").get("streak").get("current").asInt()).isEqualTo(2);
	}

}
