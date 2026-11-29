package com.gulbyte.ikizle.engine;

/**
 * `engine verify` çıktısı. Geçersiz dizide yalnızca {@code valid=false} ve
 * {@code error} gelir, sayılar {@code null} kalır.
 */
public record VerifyResult(boolean valid, String error, Integer score, Integer maxTile, Integer movesUsed,
		Integer stonesBroken, Boolean finished) {
}
