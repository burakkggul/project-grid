package com.gulbyte.ikizle.user;

import java.sql.Timestamp;
import java.util.Optional;
import java.util.UUID;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
public class UserRepository {

	private final JdbcClient jdbc;

	public UserRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public Optional<User> find(UUID id) {
		return jdbc.sql("SELECT id, display_name, country, created_at FROM users WHERE id = ?")
			.param(id)
			.query((rs, i) -> new User(rs.getObject("id", UUID.class), rs.getString("display_name"),
					rs.getString("country"), rs.getTimestamp("created_at").toInstant()))
			.optional();
	}

	public void insert(User user) {
		jdbc.sql("INSERT INTO users (id, display_name, country, created_at) VALUES (?, ?, ?, ?)")
			.params(user.id(), user.displayName(), user.country(), Timestamp.from(user.createdAt()))
			.update();
	}

	/** Hesabı ve ona bağlı her şeyi siler (ON DELETE CASCADE). */
	public boolean delete(UUID id) {
		return jdbc.sql("DELETE FROM users WHERE id = ?").param(id).update() > 0;
	}

}
