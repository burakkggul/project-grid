package com.gulbyte.ikizle.engine;

import java.nio.file.Path;
import java.time.Duration;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * `engine` programının yeri ve çağrı sınırları (GDD 05 §1).
 *
 * @param path derlenmiş program
 * @param timeout tek çağrının süre sınırı
 * @param maxConcurrent aynı anda çalışan en fazla program
 */
@ConfigurationProperties("ikizle.engine")
public record EngineProperties(Path path, Duration timeout, int maxConcurrent) {
}
