package com.gulbyte.ikizle.auth;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
public class RefreshTokenRepository {

	public record Row(UUID userId, Instant expiresAt, Instant revokedAt) {
	}

	private final JdbcClient jdbc;

	public RefreshTokenRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public void insert(byte[] hash, UUID userId, Instant now, Instant expiresAt) {
		jdbc.sql("INSERT INTO refresh_tokens (hash, user_id, created_at, expires_at) VALUES (?, ?, ?, ?)")
			.params(hash, userId, Timestamp.from(now), Timestamp.from(expiresAt))
			.update();
	}

	/** Satırı kilitleyerek okur: aynı token iki kez aynı anda kullanılamaz. */
	public Optional<Row> findForUpdate(byte[] hash) {
		return jdbc.sql("SELECT user_id, expires_at, revoked_at FROM refresh_tokens WHERE hash = ? FOR UPDATE")
			.param(hash)
			.query((rs, i) -> {
				Timestamp revoked = rs.getTimestamp("revoked_at");
				return new Row(rs.getObject("user_id", UUID.class), rs.getTimestamp("expires_at").toInstant(),
						revoked == null ? null : revoked.toInstant());
			})
			.optional();
	}

	public void revoke(byte[] hash, Instant now) {
		jdbc.sql("UPDATE refresh_tokens SET revoked_at = ? WHERE hash = ? AND revoked_at IS NULL")
			.params(Timestamp.from(now), hash)
			.update();
	}

	public void revokeAll(UUID userId, Instant now) {
		jdbc.sql("UPDATE refresh_tokens SET revoked_at = ? WHERE user_id = ? AND revoked_at IS NULL")
			.params(Timestamp.from(now), userId)
			.update();
	}

	/** Süresi bir haftadan uzun süre önce dolmuş satırları temizler. */
	public int deleteExpired(Instant before) {
		return jdbc.sql("DELETE FROM refresh_tokens WHERE expires_at < ?").param(Timestamp.from(before)).update();
	}

}
