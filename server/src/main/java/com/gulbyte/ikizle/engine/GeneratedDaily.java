package com.gulbyte.ikizle.engine;

import java.time.LocalDate;

/**
 * `engine generate` çıktısı.
 *
 * @param rule günün kuralı (core'daki takvimden)
 * @param puzzleJson bulmaca tanımı, seed dahil. Gizli tutulur.
 */
public record GeneratedDaily(LocalDate date, String rule, String puzzleJson) {
}
