# project-2048ish

Çalışma adı. Herkese aynı **günlük birleştirme bulmacası** ve asenkron online rekabet sunan bir mobil oyun. Önce Android'e (Flutter) çıkacak, tutarsa iOS'a geçilecek.

- Oyun tasarım dokümanı (GDD) ayrı bir depoda: `project-2048ish-gdd` (yerelde `../project-2048ish-gdd`).

> Not: Ürün adı henüz belirlenmedi (GDD'deki `open-questions.md`). "2048" adı ve görsel kimliği ürün içinde kullanılmayacak.

## Yapı

```
pubspec.yaml        Dart pub workspace kökü (bütün paketler tek pubspec.lock)
packages/core/      Oyun kuralları: TEK motor, saf Dart (GDD 01)
engine/             core'u kullanan komut satırı programı: play / verify / puzzle
```

Sonraki kilometre taşlarında eklenecek: `app/` (Flutter, M1), `server/` (Spring Boot, M2), `deploy/` (M2).

### `core` içinde ne nerede

| Dosya | İçerik | GDD |
|---|---|---|
| `rng.dart` | Mulberry32, 32 bit güvenli `imul32` | 01 §7.1 |
| `cell.dart` | Hücre türleri: boş, duvar, kare (×2 işaretli olabilir), joker, taş | 01 §2 |
| `board.dart` | Değiştirilemez N×N tahta, metinden okuma (`Board.parse`) | 01 §2 |
| `slide.dart` | Kaydırma, segmentler, birleşme tablosu, animasyon bilgisi | 01 §3–4 |
| `game.dart` | Hamle akışı: skor + kombo, taş hasarı, kare üretimi, oyun sonu | 01 §5–7, §9 |
| `puzzle.dart` | Bulmaca tanımı (JSON), günün kuralı takvimi, `buildPuzzle` | 01 §1, §8 |
| `replay.dart` | Hamle dizisini baştan oynatıp doğrulama | 02 §9 |

## Kurulum (bir kez)

1. Flutter'ı kur. Flutter, Dart'ı da içinde getirir.

   ```bash
   brew install --cask flutter
   ```

2. Kurulumu kontrol et. Android Studio ve Android SDK eksikleri burada listelenir. M0 için yalnızca `Flutter` satırının yeşil olması yeterli, Android kısmı M1'e kadar tamamlanmalı.

   ```bash
   flutter doctor
   ```

3. Bağımlılıkları indir (depo kökünde):

   ```bash
   dart pub get
   ```

## Testler

```bash
cd packages/core && dart test
```

```bash
cd engine && dart test
```

Kodu analiz etmek ve biçimlendirmek için (depo kökünde):

```bash
dart analyze && dart format .
```

## Terminalde oyna

Pratik modu. Yön tuşları veya WASD ile oynanır, `z` geri alır, `q` çıkar. Kural verilmezse bugünün (UTC) kuralı seçilir, seed verilmezse rastgele.

```bash
cd engine && dart run engine play --rule walls
```

Kurallar: `classic`, `walls`, `multiplier`, `stones`, `joker`, `bigBoard`, `mixed`.

Oyunun sonunda, oynanan hamle dizisini doğrulayan hazır bir `engine verify` komutu yazdırılır.

## `engine verify` (sunucu sözleşmesi)

Spring bu programı `ProcessBuilder` ile çağırır (GDD 05 §1). Girdi stdin'den, çıktı stdout'tan, ikisi de tek satır JSON:

```bash
cd engine && echo '{"puzzle":{"seed":7,"size":4,"moveBudget":60,"rules":["stones"],"walls":[],"stones":[[3,1],[2,2]],"rulesetVersion":1},"moves":"LURDLURD"}' | dart run engine verify
```

```json
{"valid":true,"score":24,"maxTile":8,"movesUsed":8,"stonesBroken":0,"finished":false}
```

| Çıkış kodu | Anlamı |
|---|---|
| 0 | Dizi geçerli |
| 1 | Dizide geçersiz hamle var ya da oyun bittikten sonra hamle gelmiş (`error` alanı nedenini söyler) |
| 2 | Hatalı girdi: bozuk JSON, eksik alan, desteklenmeyen `rulesetVersion` |

Sunucu için tek dosyalık program (Docker build içinde, linux-x64):

```bash
cd engine && dart compile exe bin/engine.dart -o build/engine
```

## Flutter kurmadan denemek (Docker)

```bash
docker run --rm -it -v "$PWD":/w -w /w dart:stable bash -c "dart pub get && cd engine && dart run engine play"
```
