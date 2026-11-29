package com.gulbyte.ikizle.leaderboard;

/**
 * Sıralamada bir satır.
 *
 * @param rank 1'den başlar; eşit skorlar aynı sırayı paylaşır
 * @param me isteği yapan oyuncu mu
 */
public record LeaderboardEntry(int rank, String displayName, String country, int score, boolean me) {
}
