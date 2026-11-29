package com.gulbyte.ikizle.streak;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;

/**
 * Seri ve seri dondurucu (GDD 02 §6).
 *
 * - Ardışık UTC günlerinde resmî denemeyi göndermek seriyi 1 artırır.
 * - Her 7 günlük seride 1 dondurucu kazanılır, en fazla 2 birikir.
 * - Kaçırılan gün kendiliğinden dondurucuyla kapatılır. Dondurucu yetmezse
 * seri sıfırlanır (dondurucular kalır).
 *
 * Veritabanında ayrıca tutulmaz: oyuncunun gönderdiği günlerden her
 * seferinde hesaplanır. Böylece geç gönderilen (ek sürede) bir gün de
 * doğru yere oturur.
 *
 * @param current bugün itibarıyla süren seri. Bugün henüz oynanmadıysa ve
 * dün oynandıysa seri sürüyor sayılır.
 * @param best en uzun seri
 * @param freezes elde kalan dondurucu (kaçırılan günler için düşülmüş)
 */
public record Streak(int current, int best, int freezes) {

	public static final int FREEZE_EVERY = 7;
	public static final int MAX_FREEZES = 2;

	/**
	 * @param playedDays gönderilmiş denemelerin günleri, artan sırada, tekrarsız
	 * @param today bugünün UTC günü
	 */
	public static Streak of(List<LocalDate> playedDays, LocalDate today) {
		int streak = 0;
		int best = 0;
		int freezes = 0;
		LocalDate last = null;
		for (LocalDate d : playedDays) {
			if (last == null || streak == 0) {
				streak = 1;
			}
			else {
				long missed = ChronoUnit.DAYS.between(last, d) - 1;
				if (missed <= freezes) {
					freezes -= (int) missed;
					streak++;
				}
				else {
					streak = 1;
				}
			}
			if (streak % FREEZE_EVERY == 0) {
				freezes = Math.min(MAX_FREEZES, freezes + 1);
			}
			best = Math.max(best, streak);
			last = d;
		}
		if (last == null) {
			return new Streak(0, 0, 0);
		}
		// Son oyundan bugüne kaçırılan günler (bugün sayılmaz: daha oynanabilir).
		long missed = Math.max(0, ChronoUnit.DAYS.between(last, today) - 1);
		if (missed > freezes) {
			return new Streak(0, best, freezes);
		}
		return new Streak(streak, best, freezes - (int) missed);
	}

}
