package com.gulbyte.ikizle.config;

import java.util.Map;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * İstemci ayarları (GDD 05 §8): en düşük desteklenen uygulama sürümü ve
 * özellik bayrakları. Eski istemci "güncelle" ekranı gösterir.
 */
@RestController
public class ConfigController {

	/** Uygulamanın build numarası (pubspec `version: x.y.z+N` içindeki N). */
	static final int MIN_BUILD = 1;

	public record Config(int minBuild, Map<String, Boolean> features) {
	}

	@GetMapping("/api/v1/config")
	public Config config() {
		return new Config(MIN_BUILD, Map.of());
	}

}
