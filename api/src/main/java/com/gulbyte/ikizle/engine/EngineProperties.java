package com.gulbyte.ikizle.engine;

import java.nio.file.Path;
import java.time.Duration;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * `engine` programının yeri ve çağrı sınırları (GDD 05 §1).
 *
 * @param path derlenmiş program
 * @param timeout tek doğrulama çağrısının süre sınırı
 * @param generateTimeout bulmaca üretiminin süre sınırı (zorluk botu birkaç
 * seed deneyebilir)
 * @param maxConcurrent aynı anda çalışan en fazla program
 * @param botRuns zorluk botunun bulmaca başına oyun sayısı (GDD 02 §2: 50)
 */
@ConfigurationProperties("ikizle.engine")
public record EngineProperties(Path path, Duration timeout, Duration generateTimeout, int maxConcurrent,
		int botRuns) {
}
