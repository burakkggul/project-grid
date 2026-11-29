package com.gulbyte.ikizle.daily;

import java.time.LocalDate;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * @param epoch 1 numaralı bulmacanın günü
 * @param daysAhead bugünden sonra kaç günün önceden üretileceği
 */
@ConfigurationProperties("ikizle.daily")
public record DailyProperties(LocalDate epoch, int daysAhead) {
}
