package com.gulbyte.ikizle.daily;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
public class DailyRepository {

	private final JdbcClient jdbc;

	public DailyRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public Optional<Daily> find(LocalDate date) {
		return jdbc.sql("SELECT date, puzzle_no, rule, puzzle::text AS puzzle FROM dailies WHERE date = ?")
			.param(date)
			.query((rs, i) -> new Daily(rs.getObject("date", LocalDate.class), rs.getInt("puzzle_no"),
					rs.getString("rule"), rs.getString("puzzle")))
			.optional();
	}

	/** [from, to] aralığında üretilmiş günler. */
	public List<LocalDate> existingDates(LocalDate from, LocalDate to) {
		return jdbc.sql("SELECT date FROM dailies WHERE date BETWEEN ? AND ?")
			.params(from, to)
			.query(LocalDate.class)
			.list();
	}

	/** Gün zaten varsa dokunmaz (iki sunucu aynı anda üretirse ilk kazanır). */
	public void insertIfAbsent(Daily daily) {
		jdbc.sql("""
				INSERT INTO dailies (date, puzzle_no, rule, puzzle)
				VALUES (?, ?, ?, ?::jsonb)
				ON CONFLICT (date) DO NOTHING
				""").params(daily.date(), daily.puzzleNo(), daily.rule(), daily.puzzleJson()).update();
	}

}
