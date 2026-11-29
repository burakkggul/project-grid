package com.gulbyte.ikizle.attempt;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import com.gulbyte.ikizle.engine.VerifyResult;

@Repository
public class AttemptRepository {

	private static final String COLUMNS = """
			user_id, date, started_at, submitted_at, moves, score, max_tile, moves_used,
			stones_broken, finished""";

	private final JdbcClient jdbc;

	public AttemptRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	/** Deneme yoksa açar. Varsa dokunmaz (start tekrarlanabilir). */
	public void startIfAbsent(UUID userId, LocalDate date, Instant now) {
		jdbc.sql("INSERT INTO attempts (user_id, date, started_at) VALUES (?, ?, ?) ON CONFLICT DO NOTHING")
			.params(userId, date, Timestamp.from(now))
			.update();
	}

	public Optional<Attempt> find(UUID userId, LocalDate date) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM attempts WHERE user_id = ? AND date = ?")
			.params(userId, date)
			.query(AttemptRepository::map)
			.optional();
	}

	/** Satırı kilitler: aynı deneme iki kez aynı anda gönderilemez. */
	public Optional<Attempt> findForUpdate(UUID userId, LocalDate date) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM attempts WHERE user_id = ? AND date = ? FOR UPDATE")
			.params(userId, date)
			.query(AttemptRepository::map)
			.optional();
	}

	public void submit(UUID userId, LocalDate date, Instant now, String moves, Long durationMs, VerifyResult r) {
		jdbc.sql("""
				UPDATE attempts SET submitted_at = ?, moves = ?, duration_ms = ?, score = ?, max_tile = ?,
				       moves_used = ?, stones_broken = ?, finished = ?
				WHERE user_id = ? AND date = ?
				""")
			.params(Timestamp.from(now), moves, durationMs, r.score(), r.maxTile(), r.movesUsed(),
					r.stonesBroken(), r.finished(), userId, date)
			.update();
	}

	/** Günün sıralamadaki konumu: gönderilmiş, işaretlenmemiş denemeler. */
	public record Standing(int players, int higher, int lower) {
	}

	public Standing standing(LocalDate date, int score) {
		return jdbc.sql("""
				SELECT count(*) AS players,
				       count(*) FILTER (WHERE score > :score) AS higher,
				       count(*) FILTER (WHERE score < :score) AS lower
				FROM attempts
				WHERE date = :date AND submitted_at IS NOT NULL AND NOT flagged
				""")
			.param("date", date)
			.param("score", score)
			.query((rs, i) -> new Standing(rs.getInt("players"), rs.getInt("higher"), rs.getInt("lower")))
			.single();
	}

	private static Attempt map(ResultSet rs, int i) throws SQLException {
		Timestamp submitted = rs.getTimestamp("submitted_at");
		return new Attempt(rs.getObject("user_id", UUID.class), rs.getObject("date", LocalDate.class),
				rs.getTimestamp("started_at").toInstant(), submitted == null ? null : submitted.toInstant(),
				rs.getString("moves"), (Integer) rs.getObject("score"), (Integer) rs.getObject("max_tile"),
				(Integer) rs.getObject("moves_used"), (Integer) rs.getObject("stones_broken"),
				(Boolean) rs.getObject("finished"));
	}

}
