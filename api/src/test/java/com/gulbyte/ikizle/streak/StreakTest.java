package com.gulbyte.ikizle.streak;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.Test;

class StreakTest {

	static final LocalDate D1 = LocalDate.of(2026, 12, 1);

	/** D1'den başlayarak verilen gün numaraları (0 = D1). */
	static List<LocalDate> days(int... offsets) {
		List<LocalDate> list = new ArrayList<>();
		for (int o : offsets) {
			list.add(D1.plusDays(o));
		}
		return list;
	}

	static List<LocalDate> range(int from, int toInclusive) {
		List<LocalDate> list = new ArrayList<>();
		for (int o = from; o <= toInclusive; o++) {
			list.add(D1.plusDays(o));
		}
		return list;
	}

	static LocalDate day(int offset) {
		return D1.plusDays(offset);
	}

	@Test
	void hicOynamamis() {
		assertThat(Streak.of(List.of(), D1)).isEqualTo(new Streak(0, 0, 0));
	}

	@Test
	void ardisikGunler() {
		assertThat(Streak.of(days(0, 1, 2), day(2))).isEqualTo(new Streak(3, 3, 0));
	}

	@Test
	void bugunHenuzOynanmadiysaSeriSurer() {
		assertThat(Streak.of(days(0, 1, 2), day(3))).isEqualTo(new Streak(3, 3, 0));
	}

	@Test
	void dondurucuYoksaKacanGunSeriyiBozar() {
		assertThat(Streak.of(days(0, 1, 2), day(4))).isEqualTo(new Streak(0, 3, 0));
		assertThat(Streak.of(days(0, 1, 2, 4), day(4))).isEqualTo(new Streak(1, 3, 0));
	}

	@Test
	void yediGundeBirDondurucu() {
		assertThat(Streak.of(range(0, 6), day(6))).isEqualTo(new Streak(7, 7, 1));
		assertThat(Streak.of(range(0, 13), day(13)).freezes()).isEqualTo(2);
		// En fazla 2 birikir.
		assertThat(Streak.of(range(0, 20), day(20)).freezes()).isEqualTo(2);
	}

	@Test
	void dondurucuKacanGunuKapatir() {
		List<LocalDate> played = range(0, 6); // 7 gün, 1 dondurucu
		played.add(day(8)); // 7. gün kaçtı
		assertThat(Streak.of(played, day(8))).isEqualTo(new Streak(8, 8, 0));
	}

	@Test
	void bekleyenKacisDondurucuyuDuser() {
		// 7 gün oynadı (1 dondurucu), dün kaçırdı, bugün henüz oynamadı.
		assertThat(Streak.of(range(0, 6), day(8))).isEqualTo(new Streak(7, 7, 0));
		// İki gün kaçırdı: dondurucu yetmez.
		assertThat(Streak.of(range(0, 6), day(9))).isEqualTo(new Streak(0, 7, 1));
	}

	@Test
	void seriBozulundugundaDondurucularKalir() {
		List<LocalDate> played = range(0, 6); // 1 dondurucu
		played.add(day(10)); // 3 gün kaçtı
		assertThat(Streak.of(played, day(10))).isEqualTo(new Streak(1, 7, 1));
	}

}
