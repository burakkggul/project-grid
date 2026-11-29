package com.gulbyte.ikizle.daily;

import java.time.LocalDate;

/**
 * Bir günün bulmacası.
 *
 * @param puzzleJson tam tanım, seed dahil. Yalnızca resmî deneme başlayınca
 * istemciye gider.
 */
public record Daily(LocalDate date, int puzzleNo, String rule, String puzzleJson) {
}
