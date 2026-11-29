package com.gulbyte.ikizle.engine;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;

import org.springframework.stereotype.Component;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;
import tools.jackson.databind.node.ObjectNode;

/**
 * Dart `engine` programını çağırır (GDD 05 §1). Oyun kuralları yalnızca
 * orada; burada kural bilgisi yok.
 *
 * Her çağrı yeni bir süreçtir. Girdi stdin'den, çıktı stdout'tan tek satır
 * JSON. Süre sınırı ve eşzamanlı çağrı sınırı {@link EngineProperties}'ten.
 */
@Component
public class EngineClient {

	/** Program çıkış kodları (engine README). */
	static final int EXIT_OK = 0;
	static final int EXIT_INVALID_MOVES = 1;
	static final int EXIT_BAD_INPUT = 2;

	private final EngineProperties props;
	private final JsonMapper json;
	private final Semaphore slots;

	public EngineClient(EngineProperties props, JsonMapper json) {
		this.props = props;
		this.json = json;
		this.slots = new Semaphore(props.maxConcurrent());
	}

	/**
	 * Hamle dizisini baştan oynatır.
	 *
	 * @param puzzleJson bulmaca tanımı (seed dahil)
	 * @param moves L/R/U/D harfleri
	 * @return geçersiz dizide {@code valid=false}
	 * @throws EngineException girdi hatalıysa ya da program çalışmadıysa
	 */
	public VerifyResult verify(String puzzleJson, String moves) {
		ObjectNode input = json.createObjectNode();
		input.set("puzzle", json.readTree(puzzleJson));
		input.put("moves", moves);
		Output out = run(List.of("verify"), json.writeValueAsString(input), props.timeout());
		if (out.exitCode() != EXIT_OK && out.exitCode() != EXIT_INVALID_MOVES) {
			throw new EngineException("verify hatalı girdi: " + out.stdout());
		}
		return json.readValue(out.stdout(), VerifyResult.class);
	}

	/**
	 * Günün bulmacasını üretir. Kural core'daki takvimden gelir; zorluk botu
	 * bandın dışındaki tahtaları eler, bu yüzden dönen bulmacanın seed'i
	 * verilenden farklı olabilir.
	 */
	public GeneratedDaily generate(LocalDate date, long seed) {
		Output out = run(List.of("generate", "--date", date.toString(), "--seed", Long.toString(seed), "--runs",
				Integer.toString(props.botRuns())), "", props.generateTimeout());
		if (out.exitCode() != EXIT_OK) {
			throw new EngineException("generate başarısız: " + out.stdout());
		}
		JsonNode node = json.readTree(out.stdout());
		JsonNode d = node.get("difficulty");
		return new GeneratedDaily(LocalDate.parse(node.get("date").asString()), node.get("rule").asString(),
				json.writeValueAsString(node.get("puzzle")), d.get("median").asInt(), d.get("reference").asInt(),
				d.get("accepted").asBoolean(), node.get("attempts").asInt());
	}

	private record Output(int exitCode, String stdout) {
	}

	private Output run(List<String> args, String stdin, Duration timeout) {
		List<String> command = new ArrayList<>();
		command.add(props.path().toString());
		command.addAll(args);
		boolean acquired = false;
		Process process = null;
		try {
			acquired = slots.tryAcquire(timeout.toMillis(), TimeUnit.MILLISECONDS);
			if (!acquired) {
				throw new EngineException("engine meşgul: " + props.maxConcurrent() + " çağrı sürüyor");
			}
			process = new ProcessBuilder(command).redirectError(ProcessBuilder.Redirect.DISCARD).start();
			// Çıktı ayrı okunur: büyük çıktıda boru dolarsa süreç beklemede kalmasın.
			InputStream stdout = process.getInputStream();
			CompletableFuture<byte[]> read = CompletableFuture.supplyAsync(() -> {
				try {
					return stdout.readAllBytes();
				}
				catch (IOException e) {
					throw new EngineException("engine çıktısı okunamadı", e);
				}
			});
			try (OutputStream in = process.getOutputStream()) {
				in.write(stdin.getBytes(StandardCharsets.UTF_8));
			}
			if (!process.waitFor(timeout.toMillis(), TimeUnit.MILLISECONDS)) {
				throw new EngineException("engine zaman aşımı: " + args.getFirst());
			}
			String text = new String(read.get(timeout.toMillis(), TimeUnit.MILLISECONDS),
					StandardCharsets.UTF_8).strip();
			return new Output(process.exitValue(), text);
		}
		catch (InterruptedException e) {
			Thread.currentThread().interrupt();
			throw new EngineException("engine çağrısı kesildi", e);
		}
		catch (EngineException e) {
			throw e;
		}
		catch (Exception e) {
			throw new EngineException("engine çalıştırılamadı: " + command.getFirst(), e);
		}
		finally {
			if (process != null && process.isAlive()) {
				process.destroyForcibly();
			}
			if (acquired) {
				slots.release();
			}
		}
	}

}
