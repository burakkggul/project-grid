package com.gulbyte.ikizle.daily;

import java.time.LocalDate;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** Günlük bulmaca API'si (GDD 05 §4.2). */
@RestController
@RequestMapping("/api/v1/daily")
public class DailyController {

	private final DailyService daily;
	private final JsonMapper json;

	public DailyController(DailyService daily, JsonMapper json) {
		this.daily = daily;
		this.json = json;
	}

	/**
	 * Bugünün meta bilgisi. Seed ve tahta yok: bulmaca ancak resmî deneme
	 * başlayınca verilir.
	 */
	public record Today(LocalDate date, int puzzleNo, String rule, int size, int moveBudget, long secondsLeft) {
	}

	@GetMapping("/today")
	public Today today() {
		LocalDate date = daily.today();
		Daily d = daily.find(date)
			.orElseThrow(() -> new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Bugünün bulmacası hazır değil"));
		JsonNode puzzle = json.readTree(d.puzzleJson());
		return new Today(d.date(), d.puzzleNo(), d.rule(), puzzle.get("size").asInt(),
				puzzle.get("moveBudget").asInt(), daily.timeLeftToday().toSeconds());
	}

}
