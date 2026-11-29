# project-grid

> **Bu repo artık kullanılmıyor (2026-11-30).** Kod, geçmişi korunarak ayrı repolara bölündü:
>
> | Repo | İçerik |
> |---|---|
> | [ikizle-core](https://github.com/burakkggul/ikizle-core) | Oyun kuralları, Dart paketi `ikizle_core` (Nexus `pub-hosted`) |
> | [ikizle-api](https://github.com/burakkggul/ikizle-api) | Spring Boot sunucu + `engine` |
> | [ikizle-app](https://github.com/burakkggul/ikizle-app) | Flutter uygulaması |
> | [ikizle-compose](https://github.com/burakkggul/ikizle-compose) | Sunucu kurulumu (docker compose) |
> | [jenkins-pipelines](https://github.com/burakkggul/jenkins-pipelines) | Jenkins generic job'ları |
>
> Aşağıdaki içerik bölünmeden önceki hâlidir.

Çalışma adı. Herkese aynı **günlük birleştirme bulmacası** ve asenkron online rekabet sunan bir mobil oyun. Önce Android'e (Flutter) çıkacak, tutarsa iOS'a geçilecek.

- Oyun tasarım dokümanı (GDD) ayrı bir depoda: [`project-grid-gdd`](https://github.com/burakkggul/project-grid-gdd) (yerelde `../project-grid-gdd`).

> Ürün adı **Ikizle** (Türkçe yazımı İkizle). Android paket adı ondan bağımsız olarak `com.gulbyte.katla`. "2048" adı ve görsel kimliği ürün içinde kullanılmayacak.

## Yapı

```
core/               Oyun kuralları: TEK motor, saf Dart (GDD 01). Uygulama ve sunucu ortak kullanır
flutter-app/        Flutter uygulaması (Android). core'u path bağımlılığıyla kullanır
api/                Spring Boot backend (Java 21, Gradle). Kuralları engine'den çağırır
api/engine/         core'u kullanan komut satırı programı (Dart): play / verify / puzzle / generate
compose/            docker-compose: api + PostgreSQL + Redis
pubspec.yaml        Dart pub workspace kökü (core + api/engine, tek pubspec.lock)
```

`flutter-app/` bilerek workspace'in dışında: workspace'te olsaydı kökteki `dart pub get` Flutter SDK'sı isterdi ve sunucunun Docker derlemesi (`engine`) bozulurdu. Bu yüzden `flutter-app/`'in kendi `pubspec.lock`'u var.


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
cd core && dart test
```

```bash
cd api/engine && dart test
```

Kodu analiz etmek ve biçimlendirmek için (depo kökünde):

```bash
dart analyze && dart format .
```

## Uygulamayı çalıştır (Android)

Emülatörü başlat (ya da USB hata ayıklaması açık bir telefon bağla), sonra:

```bash
flutter emulators --launch Medium_Phone_API_36.1
```

```bash
cd flutter-app && flutter run
```

Açılışta günün bulmacası, oradan pratik açılır. Kaydırarak (ya da klavyede yön tuşları / WASD) oynanır. Pratikte sağ üstteki ⓘ ya da kural kartı kuralı seçer, sol üstteki ⟳ yeni oyun başlatır, alttaki "Geri al" son hamleyi geri alır. Ekrandaki "Seed" değeri, aynı tahtayı `engine` ile yeniden üretmek içindir.

| Klasör | İçerik |
|---|---|
| `lib/practice/` | Pratik ekranı ve durumu (`PracticeController`: seed, kural, geri alma) |
| `lib/board/` | Tahta: jestler, girdi tamponu, animasyon planı (`move_animation.dart`, Flutter'dan bağımsız ve test edilir), kare görünümü |
| `lib/theme/` | Figma "UI v0" renkleri (açık/koyu tema, kare paleti) |
| `lib/feedback/` | Titreşim (şimdilik `HapticFeedback` yedekleri) |
| `lib/daily/` | Ana ekran ve günlük bulmaca: başlatma, cihazda devam, gönderim ve yeniden deneme (`DailySession`), sıralama |
| `lib/online/` | Sunucu istemcisi (`Api`): anonim giriş, token yenileme, uçlar |
| `lib/l10n/` | TR/EN metinler (ARB). `app_localizations*.dart` bunlardan üretilir |

Testler ve analiz:

```bash
cd flutter-app && flutter analyze && flutter test
```

Açılış ekranı günlük bulmaca (`lib/daily/`); pratik oradan açılır. Sunucu adresi derlemede verilir, varsayılan `https://ikizle.gulbyte.com` (uçlar `/api/v1/...`). Yerel sunucuyla denemek için (Docker Compose açıkken, telefon ya da emülatör bağlıyken):

```bash
adb reverse tcp:8080 tcp:8080
```

```bash
cd flutter-app && flutter run --dart-define=IKIZLE_API=http://localhost:8080
```

Debug derlemesi `http` bağlantısına izin verir; release yalnızca `https`.

Fun test için APK (imzasız debug anahtarıyla, yalnızca test amaçlı):

```bash
cd flutter-app && flutter build apk --release
```

## Terminalde oyna

Pratik modu. Yön tuşları veya WASD ile oynanır, `z` geri alır, `q` çıkar. Kural verilmezse bugünün (UTC) kuralı seçilir, seed verilmezse rastgele.

```bash
cd api/engine && dart run engine play --rule walls
```

Kurallar: `classic`, `walls`, `multiplier`, `stones`, `joker`, `bigBoard`, `mixed`.

Oyunun sonunda, oynanan hamle dizisini doğrulayan hazır bir `engine verify` komutu yazdırılır.

## `engine verify` (sunucu sözleşmesi)

Spring bu programı `ProcessBuilder` ile çağırır (GDD 05 §1). Girdi stdin'den, çıktı stdout'tan, ikisi de tek satır JSON:

```bash
cd api/engine && echo '{"puzzle":{"seed":7,"size":4,"moveBudget":60,"rules":["stones"],"walls":[],"stones":[[3,1],[2,2]],"rulesetVersion":1},"moves":"LURDLURD"}' | dart run engine verify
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
cd api/engine && dart compile exe bin/engine.dart -o build/engine
```

## Flutter kurmadan denemek (Docker)

```bash
docker run --rm -it -v "$PWD":/w -w /w dart:stable bash -c "dart pub get && cd api/engine && dart run engine play"
```

## `engine generate` (sunucu sözleşmesi)

Günün bulmacasını üretir. Kural `core`'daki haftalık takvimden gelir, seed'i sunucu seçer:

```bash
cd api/engine && dart run engine generate --date 2026-12-03 --seed 9
```

```json
{"date":"2026-12-03","rule":"stones","puzzle":{"seed":9,...},"difficulty":{"median":771,"reference":762,"accepted":true},"attempts":1}
```

Zorluk botu (`api/engine/lib/bot.dart`) bulmacayı 50 farklı stratejiyle oynar. Skorların medyanı kuralın referans medyanının ±%25'i içindeyse bulmaca kabul edilir; değilse seed'den türetilen sıradaki seed denenir (en fazla 20). Bu yüzden çıktıdaki seed girdidekinden farklı olabilir. Referanslar `api/engine/lib/difficulty.dart`'ta; kurallar ya da bot değişirse yeniden kalibre edilmeli. `--runs` bot oyun sayısını değiştirir (testlerde az).

Hatalı girdide `{"error": "..."}` yazar ve 2 ile çıkar.

## Sunucu (`api/`)

Spring Boot 4, Java 21. Oyun kuralı içermez: skor doğrulama ve bulmaca üretimi için `engine` programını `ProcessBuilder` ile çağırır (`EngineClient`, süre sınırı 2 sn, aynı anda en fazla 4).

| Uç nokta | Durum |
|---|---|
| `GET /api/v1/config` | En düşük desteklenen build numarası, özellik bayrakları |
| `GET /api/v1/daily/today` | Bulmaca no, günün kuralı, tahta boyu, hamle bütçesi, günün bitmesine kalan saniye. Seed yok. |
| `GET /api/health` | Sağlık kontrolü |
| `POST /api/v1/auth/anonymous` | `{installId, country?, lang?}` → erişim + yenileme token'ı. Aynı kurulum kimliği aynı hesaba girer. |
| `POST /api/v1/auth/refresh` | `{refreshToken}` → yeni token çifti. Eski token iptal olur; iptal edilmiş token tekrar gelirse kullanıcının bütün token'ları iptal edilir. |
| `GET /api/v1/me` | Profil ve seri: `{current, best, freezes}` (token ister) |
| `DELETE /api/v1/me` | Hesabı ve bütün verisini kalıcı olarak siler (token ister) |
| `POST /api/v1/daily/{date}/start` | Bugünün resmî denemesini başlatır, tam bulmacayı (seed dahil) döner. Tekrarlanabilir; gönderilmişse sonucu da döner. (token ister) |
| `POST /api/v1/daily/{date}/submit` | `{moves: "LURD…", durationMs?}` → sunucunun `engine verify` ile hesapladığı skor, sıra, oyuncu sayısı, yüzdelik (`betterThan`) ve seri (`streak`). Aynı dizi tekrar gelirse aynı sonuç; farklı dizi 409, oynanamaz dizi 422, süre geçtiyse 410. (token ister) |
| `GET /api/v1/leaderboard/{date}?scope=global\|country` | Oyuncu sayısı, ilk 100, oyuncunun kendi satırı ve etrafındaki ±10 kişi. Eşit skorlar aynı sırayı paylaşır. Son 3 günde açılan hesaplar ilk 100 listesinde görünmez (kendileri hariç). (token ister) |

Kimlik: kendi JWT'lerimiz (HS256, 1 saat). Yenileme token'ı 180 gün, tek kullanımlık; veritabanında yalnızca SHA-256 özeti durur. Kurulum kimliğinin de yalnızca özeti saklanır. İmza anahtarı `IKIZLE_AUTH_JWT_SECRET` (base64, en az 32 bayt); yoksa sunucu açılmaz.

Gönderim, gün bittikten sonra 24 saat daha kabul edilir (`ikizle.daily.submit-grace`): çevrimdışı oynayıp sonra bağlanan oyuncu için.

Açılışta ve her saat bugün ile 14 gün ilerisi için eksik bulmacalar üretilir (`dailies` tablosu, seed gizli). 1 numaralı bulmacanın günü `ikizle.daily.epoch` (ortam değişkeni `IKIZLE_DAILY_EPOCH`).

Testler (Docker açık olmalı: PostgreSQL ve Redis Testcontainers ile gelir; `engine` bu makine için otomatik derlenir):

```bash
cd api && ./gradlew test
```

Yerelde çalıştırmak (PostgreSQL ve Redis'i Testcontainers başlatır):

```bash
cd api && ./gradlew bootTestRun
```

## Sunucuyu kurmak (`compose/`)

Beta evdeki sunucuda, canlı Türkiye'de bir VPS'te aynı dosyayla çalışır. Sunucu yalnızca `127.0.0.1:8080`'de dinler; TLS ve dış erişim ters vekilde. Alan adı `ikizle.gulbyte.com`: ters vekil bu adrese gelen istekleri olduğu gibi (önek silmeden) `127.0.0.1:8080`'e iletir. API `/api/v1/...`, sağlık kontrolü `/api/health`.

```bash
cd compose && cp .env.example .env
```

`.env` içine `POSTGRES_PASSWORD` ve `IKIZLE_AUTH_JWT_SECRET` (`openssl rand -base64 32`) yazıldıktan sonra:

```bash
cd compose && docker compose up -d --build
```

