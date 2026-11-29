package com.gulbyte.ikizle.daily;

import java.time.Duration;
import java.time.LocalDate;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * @param epoch 1 numaralı bulmacanın günü
 * @param daysAhead bugünden sonra kaç günün önceden üretileceği
 * @param submitGrace gün bittikten sonra gönderimin hâlâ kabul edildiği süre
 * (çevrimdışı oynayıp sonra bağlanan oyuncu için)
 */
@ConfigurationProperties("ikizle.daily")
public record DailyProperties(LocalDate epoch, int daysAhead, Duration submitGrace) {
}
