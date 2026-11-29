package com.gulbyte.ikizle;

import java.time.Clock;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;
import org.springframework.context.annotation.Bean;
import org.springframework.scheduling.annotation.EnableScheduling;

/** Ikizle backend'i: veri ve API. Oyun kuralları `engine` programında (GDD 05). */
@SpringBootApplication
@ConfigurationPropertiesScan
@EnableScheduling
public class ServerApplication {

	public static void main(String[] args) {
		SpringApplication.run(ServerApplication.class, args);
	}

	/** Gün sınırı UTC (GDD 02 §1). Testlerde sabit saat verilir. */
	@Bean
	Clock clock() {
		return Clock.systemUTC();
	}

}
