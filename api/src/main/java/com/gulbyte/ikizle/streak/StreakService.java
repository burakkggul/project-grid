package com.gulbyte.ikizle.streak;

import java.time.LocalDate;
import java.util.UUID;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import com.gulbyte.ikizle.daily.DailyService;

@Service
public class StreakService {

	private final JdbcClient jdbc;
	private final DailyService daily;

	public StreakService(JdbcClient jdbc, DailyService daily) {
		this.jdbc = jdbc;
		this.daily = daily;
	}

	public Streak of(UUID userId) {
		var days = jdbc.sql("SELECT date FROM attempts WHERE user_id = ? AND submitted_at IS NOT NULL ORDER BY date")
			.param(userId)
			.query(LocalDate.class)
			.list();
		return Streak.of(days, daily.today());
	}

}
