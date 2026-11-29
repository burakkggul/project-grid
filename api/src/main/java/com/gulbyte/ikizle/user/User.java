package com.gulbyte.ikizle.user;

import java.time.Instant;
import java.util.UUID;

/** Oyuncu. Kişisel veri yok: görünen ad ve isteğe bağlı ülke. */
public record User(UUID id, String displayName, String country, Instant createdAt) {
}
