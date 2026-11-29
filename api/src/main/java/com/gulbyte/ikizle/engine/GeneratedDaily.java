package com.gulbyte.ikizle.engine;

import java.time.LocalDate;

/**
 * `engine generate` çıktısı.
 *
 * @param rule günün kuralı (core'daki takvimden)
 * @param puzzleJson bulmaca tanımı, seed dahil. Gizli tutulur.
 * @param botMedian zorluk botunun medyan skoru
 * @param reference kuralın referans medyanı
 * @param accepted medyan bandın içinde mi (değilse denenenlerin en yakını)
 * @param attempts denenen seed sayısı
 */
public record GeneratedDaily(LocalDate date, String rule, String puzzleJson, int botMedian, int reference,
		boolean accepted, int attempts) {
}
