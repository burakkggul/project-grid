package com.gulbyte.ikizle.attempt;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** Bir oyuncunun bir günkü resmî denemesi. Gönderilmediyse sonuç alanları boş. */
public record Attempt(UUID userId, LocalDate date, Instant startedAt, Instant submittedAt, String moves,
		Integer score, Integer maxTile, Integer movesUsed, Integer stonesBroken, Boolean finished) {

	public boolean submitted() {
		return submittedAt != null;
	}

}
