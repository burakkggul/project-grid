package com.gulbyte.ikizle.user;

import java.util.List;
import java.util.random.RandomGenerator;

/**
 * Varsayılan görünen ad: rastgele ve zararsız, ör. "Mavi Kaplumbağa 42"
 * (GDD 02 §3). Oyuncu sonra değiştirebilir.
 */
public final class DisplayNames {

	private static final List<String> TR_ADJ = List.of("Mavi", "Kırmızı", "Yeşil", "Sarı", "Mor", "Turuncu",
			"Pembe", "Gümüş", "Altın", "Neşeli", "Sakin", "Hızlı", "Cesur", "Meraklı", "Uykucu", "Minik");

	private static final List<String> TR_ANIMAL = List.of("Kaplumbağa", "Tilki", "Baykuş", "Panda", "Penguen",
			"Sincap", "Yunus", "Kirpi", "Kedi", "Ahtapot", "Zürafa", "Kartal", "Tavşan", "Ayı", "Martı", "Kunduz");

	private static final List<String> EN_ADJ = List.of("Blue", "Red", "Green", "Yellow", "Purple", "Orange",
			"Pink", "Silver", "Golden", "Cheerful", "Calm", "Swift", "Brave", "Curious", "Sleepy", "Tiny");

	private static final List<String> EN_ANIMAL = List.of("Turtle", "Fox", "Owl", "Panda", "Penguin", "Squirrel",
			"Dolphin", "Hedgehog", "Cat", "Octopus", "Giraffe", "Eagle", "Rabbit", "Bear", "Gull", "Beaver");

	private DisplayNames() {
	}

	/** {@code lang} "tr" ise Türkçe, değilse İngilizce. */
	public static String random(String lang, RandomGenerator random) {
		boolean tr = "tr".equalsIgnoreCase(lang);
		List<String> adj = tr ? TR_ADJ : EN_ADJ;
		List<String> animal = tr ? TR_ANIMAL : EN_ANIMAL;
		return adj.get(random.nextInt(adj.size())) + " " + animal.get(random.nextInt(animal.size())) + " "
				+ (10 + random.nextInt(90));
	}

}
