package com.gulbyte.ikizle.leaderboard;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/**
 * Günün sıralaması doğrudan PostgreSQL'den, (date, score) indeksiyle.
 * Oyuncu sayısı büyüyünce Redis sıralı kümesi önüne konabilir (GDD 05 §4.1).
 */
@Repository
public class LeaderboardRepository {

	/**
	 * Günün gönderilmiş, işaretlenmemiş denemeleri; sıra ({@code rnk}, eşitler
	 * aynı) ve konum ({@code pos}, eşitlikte önce gönderen önde).
	 * {@code :country} null ise bütün ülkeler.
	 */
	private static final String RANKED = """
			SELECT a.user_id, u.display_name, u.country, u.created_at, a.score,
			       rank() OVER (ORDER BY a.score DESC) AS rnk,
			       row_number() OVER (ORDER BY a.score DESC, a.submitted_at, a.user_id) AS pos
			FROM attempts a JOIN users u ON u.id = a.user_id
			WHERE a.date = :date AND a.submitted_at IS NOT NULL AND NOT a.flagged
			  AND (CAST(:country AS text) IS NULL OR u.country = :country)
			""";

	private final JdbcClient jdbc;

	public LeaderboardRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public int players(LocalDate date, String country) {
		return jdbc.sql("SELECT count(*) FROM (" + RANKED + ") r")
			.param("date", date)
			.param("country", country)
			.query(Integer.class)
			.single();
	}

	/**
	 * İlk {@code limit} satır. {@code newAccountsBefore}'dan sonra açılmış
	 * hesaplar listede gösterilmez (oyuncunun kendisi hariç), sıraları
	 * değişmez (GDD 02 §9).
	 */
	public List<LeaderboardEntry> top(LocalDate date, String country, UUID me, int limit, Instant newAccountsBefore) {
		return jdbc.sql("SELECT * FROM (" + RANKED + ") r WHERE (r.created_at < :cutoff OR r.user_id = :me) "
				+ "ORDER BY pos LIMIT :limit")
			.param("date", date)
			.param("country", country)
			.param("cutoff", Timestamp.from(newAccountsBefore))
			.param("me", me)
			.param("limit", limit)
			.query((rs, i) -> entry(rs, me))
			.list();
	}

	/** Oyuncunun önündeki ve arkasındaki {@code span} kişi, kendisi dahil. */
	public List<LeaderboardEntry> around(LocalDate date, String country, UUID me, int span) {
		return jdbc.sql("WITH r AS (" + RANKED + ") SELECT * FROM r "
				+ "WHERE pos BETWEEN (SELECT pos FROM r WHERE user_id = :me) - :span "
				+ "AND (SELECT pos FROM r WHERE user_id = :me) + :span ORDER BY pos")
			.param("date", date)
			.param("country", country)
			.param("me", me)
			.param("span", span)
			.query((rs, i) -> entry(rs, me))
			.list();
	}

	private static LeaderboardEntry entry(ResultSet rs, UUID me) throws SQLException {
		return new LeaderboardEntry(rs.getInt("rnk"), rs.getString("display_name"), rs.getString("country"),
				rs.getInt("score"), rs.getObject("user_id", UUID.class).equals(me));
	}

}
