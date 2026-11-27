# Google Play Console: Hesabı Yeniden Açma ve İlk Yayın Rehberi

> Hazırlanma tarihi: 27 Kasım 2026. Google bu kuralları sık değiştirir. Para ödemeden önce sondaki resmî kaynaklara bir kez daha bakın.

## Özet: kritik yol

Bu sürecin en uzun kısmı kod değil, **hesap doğrulama ve 14 günlük kapalı test**. O yüzden hesabı oyun bitmeden, **hemen** açın. Sonra test kanalına ilk derlemeyi koyabilecek hale gelin.

| Aşama | Tahmini süre | Ne zaman başlamalı |
|---|---|---|
| Hesap açma + $25 ödeme | 1 saat | Hemen |
| Kimlik / adres / telefon / cihaz doğrulama | Birkaç gün (bazen 1–2 hafta) | Hemen |
| 20/B istisna belgesi + istisna banka hesabı | ~1–2 hafta | İlk gelirden (IAP ya da reklam) **önce** |
| Kapalı test: 12+ test kullanıcısı, kesintisiz 14 gün | En az 14 gün | Oynanabilir ilk sürüm hazır olunca |
| Üretime (production) erişim başvurusu incelemesi | Genelde ≤ 7 gün | 14 gün dolunca |
| İlk sürümün incelemesi | Birkaç saat – birkaç gün | Erişim onaylanınca |

**Gerçekçi toplam:** Hesap açıldıktan sonra mağazada herkese açık olmak için en az **3–5 hafta**.

**Verilen kararlar:**

| Konu | Karar |
|---|---|
| Geliştirici Google hesabı | `burakgul.dev@gmail.com` (yeni açıldı; eski hesap 7 Nisan 2024'te kapatıldı) |
| Hesap türü | **Kişisel** (şirket yok) |
| Geliştirici adı (marka) | **GulByte**. Bu yazımla her yerde aynı kullanılacak. Eski "Burak GÜL" adı kapanan hesapta kaldığı için kullanılamıyor. |
| Alan adı | **`gulbyte.com`**: Cloudflare Registrar'dan $11,70'e alındı. DNS de Cloudflare'de. |
| Gelirin tahsili | GVK mükerrer 20/B **istisna hesabı** (Türkiye'de bir bankada). Tüm Play ve AdMob ödemeleri yalnızca bu hesaba gelecek. |
| Destek e-postası | `support@gulbyte.com`: Cloudflare Email Routing ile `burakgul.dev@gmail.com`'a yönleniyor. Play'de herkese açık geliştirici e-postası bu. Google'ın kritik bildirimleri doğrudan Gmail'e geliyor. |
| Web sitesi | **https://gulbyte.com** yayında. Statik site, nginx, vega sunucusu (Almanya). EN/TR, dil tarayıcıya göre seçiliyor. Search Console'da doğrulandı, Play Console'a web sitesi olarak eklendi. |
| Sitenin gizlilik sayfası | `/privacy` (EN) ve `/tr/gizlilik` (TR, KVKK aydınlatma metni dahil). Yalnızca siteyi kapsar. Oyunun sayfaları ayrı olacak: `/<oyun>/privacy` ve `/tr/<oyun>/gizlilik`. |
| Site analitiği | Matomo **log analytics** (Matomo Türkiye'de: `ua.burakgul.com.tr`, site ID 2). Sitede JS ya da çerez yok. nginx IP'nin son 2 baytını loga yazmadan siler. Loglar her gece logrotate ile aktarılıyor. |

---

## 0. Eski hesabın durumunu anlamak

Google, şu durumdaki hesapları "etkin değil" diye kapatıyor:

- **Uygulaması olmayan hesap:** Bir yıldan eski ve hiç inceleme için uygulama göndermemiş.
- **Uygulaması olan hesap:** Bir yıldan eski, tüm uygulamaların toplam yüklemesi 1.000'in altında, telefon ve e-posta doğrulanmamış **ve** son 180 günde Play Console'a girilmemiş.

Kapatmadan önce 60, 30 ve 7 gün kala e-posta gönderiliyor. Kapanan hesabın **$25 ücreti iade edilmiyor**.

Bilmeniz gerekenler:

- **Eski hesabı geri açmaya uğraşmayın.** Resmî sayfada geri açma diye bir yol tanımlı değil. Topluluk yanıtlarında da "yeniden etkinleştirilemez" deniyor. Geri açılsa bile aynı kurallarla tekrar kapanabilir.
- **Etkinlik nedeniyle kapanma bir ceza değil.** Google, bunun ileride yeni hesap açmanızı engellemeyeceğini açıkça yazıyor. (Politika ihlali nedeniyle *sonlandırılan* hesaplar farklı. Onlarda yeni hesaplar da kapatılıyor. Sizin durumunuz bu değil.)
- **Aynı Gmail tekrar kullanılabilir mi?** Resmî bir yanıt yok. Topluluk yanıtları farklı bir Google hesabı gerektiğini söylüyor. Öneri için 1. adıma bakın.

**Bizim hesabın durumu** (Play Console → Policy status):

- Uyarı 30 Ocak 2024'te gönderildi. Son tarih 30 Mart 2024'tü.
- Hesap 7 Nisan 2024'te kullanılmadığı için kapatıldı. Politika ihlali yok.
- Google'ın notu: "To start publishing apps on Google Play, create a new account." Yani geri açma yok, yeni hesap açmak gerekiyor.

---

## 1. Google hesabı ✅

`burakgul.dev@gmail.com` yalnızca geliştirici işleri için açıldı. Eski hesap kullanılmıyor.

Yapılacaklar:

- [ ] **2 adımlı doğrulamayı** açın. Play Console zaten istiyor.
- [ ] **Kurtarma telefonu ve e-postası** ekleyin. Bu hesap sahiplik hesabı olacak, kaybedilirse uygulamaya erişim de gider.
- [ ] (İsteğe bağlı) Kişisel Gmail'inizi daha sonra Play Console'a **kullanıcı / yönetici** olarak ekleyin. Günlük işleri o hesapla yapabilirsiniz.

---

## 2. Hesap türü: Kişisel ✅

Şirket olmadığı için **kişisel hesap** açılıyor. Bunun sonuçları:

- **12 test kullanıcısı / 14 gün kapalı test kuralı** geçerli (bkz. 9. adım).
- **Android cihaz doğrulaması** gerekiyor (bkz. 4. adım).
- Mağazada geliştirici olarak adınız, ya da seçtiğiniz geliştirici adı görünür.
- Para kazanmaya başlayınca **tacir** sayılırsınız. Bu durumda **adresiniz ve telefon numaranız Google Play'de herkese açık** görünür (bkz. 4. adım).
- Hesap türünü sonradan değiştirmek kolay değil. İleride şirket kurarsanız yeni bir kurum hesabı açıp uygulamayı oraya **taşırsınız** (app transfer). Kullanıcılar ve yorumlar uygulamayla birlikte taşınır.

---

## 3. Kayıt ve ödeme

1. `burakgul.dev@gmail.com` ile girişliyken [play.google.com/console/signup](https://play.google.com/console/signup) adresine gidin. 18 yaşından büyük olmanız gerekiyor.
2. Hesap türü olarak **"Yourself" / Kişisel** seçin.
3. **Geliştirici Dağıtım Sözleşmesi'ni** (Developer Distribution Agreement) okuyup kabul edin.
4. **$25 tek seferlik kayıt ücretini** ödeyin.
   - Kart **kendi adınıza** olmalı ve isim kimlikteki adla aynı olmalı. Bilgiler tutmazsa Google ücreti iade etmiyor.
   - Kartın yurt dışı / internet alışverişine açık olması gerekiyor. Banka sanal kartı da genelde çalışır.
5. **Geliştirici profili** bilgilerini girin:
   - **Geliştirici adı:** `GulByte`. Mağazada görünen ad bu. Sonradan değiştirilebilir.
   - **İletişim e-postası** (herkese açık): `support@gulbyte.com` gibi bir adres önerilir.
     - Cloudflare'in ücretsiz **Email Routing** özelliğiyle bu adrese gelen postalar `burakgul.dev@gmail.com`'a yönlendirilir.
     - Kurulmadan önce geçici olarak `burakgul.dev@gmail.com` da yazılabilir.
   - **Telefon numarası.**
   - **Web sitesi:** `https://gulbyte.com`. Kişisel hesapta isteğe bağlı, ama gizlilik politikası buradan yayınlanacak (bkz. 7. adım).

---

## 4. Kimlik ve iletişim doğrulaması

Hesap doğrulanmadan uygulama inceleme için gönderilemiyor.

1. **Yasal ad ve adres:** Kimlikteki adla birebir aynı olsun. Bu adres ileride vergi dairesi ve bankadaki bilgilerle de tutarlı olmalı (bkz. 5. adım).
2. **Kimlik belgesi:** T.C. kimlik kartı ya da pasaport. Şartlar:
   - Süresi dolmamış olmalı.
   - **Renkli** olmalı.
   - **Fotokopi değil**, belgenin kendisinin fotoğrafı ya da taraması olmalı.
3. **Adres doğrulaması:** Bazı hesaplardan adres belgesi isteniyor (ör. e-Devlet yerleşim yeri belgesi ya da fatura). İstenirse kimlikle aynı ad ve adresi taşıyan güncel bir belge yükleyin.
4. **E-posta doğrulaması:** Gelen 6 haneli kodu girin.
5. **Telefon doğrulaması:** Numarayı `+90 5xx xxx xx xx` biçiminde girin. SMS ya da sesli aramayla gelen 6 haneli kodu girin.
6. **Android cihaz doğrulaması:**
   - Gerçek bir Android telefona **Play Console uygulamasını** kurun.
   - `burakgul.dev@gmail.com` ile girin ve istenen adımı tamamlayın.
   - Emülatör kabul edilmiyor.

**Tacir durumu beyanı (Trader status):**

- Yeni hesaplar bu beyanı hesap açar açmaz yapmak zorunda.
- Reklam ya da uygulama içi satın almayla para kazanılacağı için **"Tacirim"** seçeneği doğru seçim.
- **Sonuç:** Kişisel hesapta telefon numaranız ve adresiniz Google Play'deki uygulama sayfasında herkese açık görünür. 1 Mart 2027'den itibaren bu tüm kullanıcılara gösteriliyor.
- "Tacir değilim" derseniz AB ve Birleşik Krallık kullanıcılarına "tüketici hakları geçerli değildir" uyarısı gösteriliyor. Gelir elde ederken bu beyan doğru olmaz.
- Görünecek telefon için kişisel hattınız yerine ayrı bir numara kullanmayı düşünebilirsiniz. Numara yine de doğrulanabilir olmalı.

---

## 5. Gelir, vergi ve ödeme hesabı (20/B istisnası)

Gelir **GVK mükerrer 20/B** kapsamındaki "mobil uygulama geliştiriciliği kazanç istisnası" ile alınacak. Özet:

- Gelir, Türkiye'deki bir bankada bu iş için açılmış **istisna hesabına** gelir.
- Banka, hesaba giren tutardan **%15 gelir vergisi kesintisi** (stopaj) yapar.
- Yıllık kazanç sınırın altında kaldıkça **ayrı bir beyanname vermezsiniz** ve şirket kurmanız gerekmez.
- **2026 sınırı:** GVK 103. maddedeki 4. gelir dilimi tutarı. Kaynaklarda yaklaşık **5,3 milyon TL** olarak geçiyor. Sınır her yıl güncellenir.
- **Sınır aşılırsa:** O yıl için istisna kalkar ve kazancın **tamamı** için yıllık gelir vergisi beyannamesi verilir. Banka kesintileri bu vergiden düşülür.
- **Kritik şart:** Bu faaliyetten gelen **tüm** tahsilat **yalnızca** bu hesaba gelmeli. Başka bir hesaba (ör. normal maaş hesabınıza) tek bir Google ödemesi yatarsa istisna tehlikeye girer.

> ⚠️ Kaynakların çoğu mali müşavir ve avukat blogları. Güncel sınır tutarını ve şartları, ilk ödemeden önce **vergi dairesinden ya da bir mali müşavirden** teyit edin.

### 5.1 Sıralama: önce istisna hesabı, sonra Google'a banka bilgisi

**İlk gelir gelmeden önce** bu sırayla gidin:

1. **İstisna belgesini alın.**
   - [dijital.gib.gov.tr](https://dijital.gib.gov.tr) adresine e-Devlet ile girin.
   - Dilekçeler bölümünde "sosyal içerik" araması yapın.
   - **"Sosyal İçerik Üreticiliği İstisna Belgesi Talebi Dilekçesi (GVK Mük. 20/B Maddesi)"** dilekçesini gönderin.
   - Başvuru, ikamet adresinize bağlı vergi dairesine gider. Yanıt yaklaşık 1 hafta sürüyor.
   - Ek belge yüklemek zorunlu değil. Faaliyet olarak üç kutu da işaretlenebilir (içerik, uygulama, hizmet geliştiriciliği); sonradan YouTube gibi bir faaliyet eklenirse yeniden başvuru gerekmez.
   - Dilekçe ekranı "4/b işe giriş bildirimi yapılacak" uyarısı verir. 4/a (SGK'lı) tam ay çalışılan sürece 5510 m. 53 gereği 4/a öncelikli sayılır, Bağ-Kur primi doğmaz. Belge gelince e-Devlet'te 4/b kaydı ya da prim borcu oluşmadığını kontrol edin. İşten ayrılınca ya da eksik günlü aylarda 4/b primi gündeme gelebilir.
   - **Durum:** 27.11.2026'da Etimesgut Vergi Dairesi'ne üç faaliyetle gönderildi, yanıt bekleniyor.
2. **Banka hesabını açın.**
   - Belgeyle bir bankaya gidin ve bu iş için ayrı bir hesap açtırın. Bankalar bunu "sosyal içerik üreticisi / mobil uygulama geliştirici hesabı" adıyla açıyor.
   - Var olan bir hesabınızı da belgeyi bankaya ibraz ederek bu amaçla kullanabilirsiniz. Ama o hesaba **başka hiçbir gelir** girmemeli. Ayrı, yeni bir hesap en temizi.
   - **TL hesabı** açın. Google Play ödemeleri Türkiye'deki geliştiricilere TRY olarak yapılıyor. AdMob'un ödeme para birimini de kontrol edin. Döviz gelecekse bankaya istisna kapsamında döviz hesabı açılıp açılamayacağını sorun.
3. **IBAN'ı vergi dairesine bildirin.**
   - Dijital Vergi Dairesi'nden **"Sosyal İçerik Üreticiliği Banka Bilgileri Bildirimi"** dilekçesini gönderin.
   - Hesap açıldıktan sonra **1 ay içinde** bildirmeniz gerekiyor.
4. **Bu hesabı Google tarafına tanımlayın** (bkz. 5.2 ve 5.3).

### 5.2 Play Console ödeme profili (uygulama içi satın alma için)

Uygulama içi satın alma (IAP) ya da abonelik varsa Play Console'da bir satıcı (merchant) hesabı gerekiyor.

1. Play Console'da **Ayarlar → Ödeme profili** bölümünden bir satıcı hesabı oluşturun.
   - **Türkiye hem geliştirici hem satıcı kaydı için destekleniyor.** Varsayılan para birimi TRY.
   - Profil türü: **Bireysel**.
2. Ödeme profilindeki yasal ad ve adres, geliştirici hesabındakiyle ve kimlikteki bilgilerle **aynı olmalı.** Satıcı hesabı geliştirici hesabına bağlandıktan sonra değiştirilemez.
3. Ödeme yöntemi olarak **yalnızca 20/B istisna hesabının IBAN'ını** ekleyin. Hesap sahibi adı, kimlikteki adla aynı olmalı.
   - Google, küçük bir deneme ödemesiyle hesabı doğrulayabilir. Bu tutar da istisna hesabına gelir, sorun değil.
4. **ABD vergi formu (W-8BEN, bireysel):**
   - Ödeme profilinde **Vergi bilgileri** bölümünden doldurulur.
   - Türk vatandaşı olduğunuzu ve ABD'de faaliyetiniz olmadığını beyan edersiniz.
   - Türkiye–ABD çifte vergilendirme anlaşmasını seçin. Böylece ABD'deki satışlardan Google'ın yapabileceği ABD kesintisi düşer ya da sıfırlanır.
   - Bu form Türkiye'deki %15 kesintiyi etkilemez. İkisi ayrı konular.

### 5.3 AdMob (reklam geliri için)

AdMob ödemeleri Play Console'dan değil, **AdMob'un kendi ödeme ayarlarından** yapılıyor.

1. AdMob hesabını `burakgul.dev@gmail.com` ile açın.
2. **Ödemeler → Ayarlar** bölümünde ödeme profilini **bireysel** olarak, aynı yasal ad ve adresle oluşturun.
3. Banka hesabı olarak **aynı 20/B istisna hesabını** girin.
4. Vergi bilgileri bölümünde W-8BEN'i burada da doldurun.
5. AdMob, bakiye ödeme eşiğine ulaşınca aylık ödeme yapar.

### 5.4 Kontrol edilecekler

- [ ] Google'a ve AdMob'a girilen her banka bilgisi **yalnızca** istisna hesabının IBAN'ı.
- [ ] İstisna hesabına başka gelir (maaş, kira, arkadaştan gelen para vb.) girmiyor.
- [ ] Yıllık toplam gelir sınıra yaklaşırsa mali müşavirle görüşülecek.
- [ ] Sabit giderler (sunucu, alan adı, $25 ücret vb.) bu modelde vergiden düşülmüyor. %15 brüt tutardan kesiliyor. Gelir büyürse şirket kurmanın daha avantajlı olup olmadığı yeniden değerlendirilecek.

IAP ve AdMob ödeme profillerini, para kazandıran ilk sürümden önce kurmanız yeterli. Kapalı testi beklemek zorunda değilsiniz. **Ama istisna belgesi ve banka hesabı, Google'a IBAN girmeden önce hazır olmalı.**

---

## 6. Uygulamayı oluşturma ve teknik hazırlık

### 6.1 Play Console'da uygulama kaydı

1. **Uygulama oluştur** düğmesine basın.
2. Uygulama adını, varsayılan dili (Türkçe ya da İngilizce), "Oyun" türünü ve "Ücretsiz" seçeneğini girin. **Ücretsiz seçilen bir uygulama sonradan ücretliye çevrilemiyor.** Oyun ücretsiz + IAP olacağı için sorun değil.
3. Bildirimleri kabul edin.

### 6.2 Derleme (Flutter) için gerekenler

| Gereksinim | Ayrıntı |
|---|---|
| **Paket adı** (`applicationId`) | Ör. `com.<stüdyo>.<oyun>`. İlk yüklemeden sonra **asla değiştirilemez.** "2048" içermesin. |
| **Hedef API düzeyi** | 31 Ağustos 2026'dan beri yeni uygulamalar ve güncellemeler **Android 16 (API 36)** ya da üstünü hedeflemek zorunda (`targetSdk = 36`). Güncel Flutter sürümüyle bu genelde varsayılan. |
| **Paket biçimi** | **Android App Bundle (`.aab`)**: `flutter build appbundle --release` |
| **İmzalama** | **Play App Signing** açık (yeni uygulamalarda zorunlu). Siz yalnızca bir **yükleme anahtarı** (upload keystore) üretirsiniz. |
| **16 KB bellek sayfası** | Güncel Flutter (3.32 ve üstü) bunu karşılıyor. Sorun genelde yerel (native) kütüphane kullanan eklentilerden çıkar. Play Console'daki "Memory page size" uyarısına bakın. Resmî son tarih 1 Şubat 2027. |
| **Sürüm numarası** | `pubspec.yaml` içindeki `version: 1.0.0+1`. Her yüklemede `+` sonrasındaki sayı (versionCode) **artmalı.** |

**Yükleme anahtarı (keystore) uyarısı:**

- `upload-keystore.jks` dosyasını ve parolasını **depoya koymayın.** `.gitignore`'a ekleyin.
- Parola yöneticisine ve bir bulut yedeğine birlikte kaydedin.
- Kaybederseniz Play Console üzerinden yükleme anahtarı sıfırlama talebi açabilirsiniz, ama günler sürer.

---

## 7. Uygulama içeriği beyanları (App content)

Play Console → **Politika → Uygulama içeriği** bölümü. Kapalı teste geçebilmek için bunların neredeyse hepsi ve "uygulama kurulumu" (app setup) tamamlanmış olmalı.

1. **Gizlilik politikası URL'si:** Herkese açık bir web sayfası olmalı. PDF ya da Google Docs yerine düz bir sayfa önerilir. Kendi sunucunuzda basit bir statik sayfa yeterli, ör. `https://gulbyte.com/<oyun>/privacy`. Her uygulamanın kendi sayfası olsun, çünkü ileride ikinci bir uygulama da gelecek. İçinde şunlar olsun:
   - Hangi verileri topladığınız (hesap bilgileri, skorlar, cihaz bilgileri).
   - **Matomo** analitiği ve **GlitchTip** çökme raporları.
   - Verilerin nerede tutulduğu (Almanya sunucusu).
   - Saklama süresi ve iletişim adresi.
   - KVKK ve GDPR açısından kullanıcı hakları.
2. **Veri güvenliği formu (Data safety):** Gizlilik politikasıyla **tutarlı** olmalı. Bizim yapımızda büyük olasılıkla beyan edilecekler:
   - Uygulama etkinliği (oyun skorları, etkileşim) → Matomo ve oyun veritabanı.
   - Uygulama bilgileri ve performans (çökme kayıtları, tanılama) → GlitchTip.
   - Hesap kullanılacaksa: kullanıcı kimlikleri ve takma ad / e-posta.
   - Verinin aktarım sırasında şifrelendiği (HTTPS) ve kullanıcının silme isteyebileceği.
   - Reklam SDK'sı eklenirse (ör. AdMob) onun topladığı veriler de beyan edilmeli.
3. **Hesap silme gereksinimi:** Oyunda **hesap oluşturma** varsa iki şey zorunlu:
   - Uygulama içinde hesap silme seçeneği.
   - Uygulamayı kurmadan da erişilebilen bir **web adresinde** hesap ve veri silme isteği yolu, ör. `https://gulbyte.com/<oyun>/delete-account`.

   Bunu backend tasarımına şimdiden ekleyin.
4. **İçerik derecelendirmesi (IARC anketi):** Şiddet, kumar ve benzeri sorular. Bir bulmaca oyunu büyük olasılıkla "3+ / Herkes" çıkar. **Kumar benzeri ödül sistemi** (ganimet kutusu vb.) varsa dürüstçe işaretleyin.
5. **Hedef kitle ve içerik:**
   - **13 yaş altını hedef kitleye dahil ederseniz** "Families" (Aile) politikası devreye girer. Reklam ve SDK kısıtları çok sıkı.
   - Bilinçli bir çocuk oyunu yapmıyorsanız hedef yaşı **13+** ya da **18+** seçin.
6. **Reklamlar:** Uygulamada reklam var mı? Evet ya da hayır.
7. **Uygulama erişimi:** Bazı bölümler giriş gerektiriyorsa incelemeci için bir **test hesabı** bilgisi verin.
8. Diğer beyanlar (devlet uygulaması, finans, sağlık, haber vb.): Hepsine "hayır" diyeceksiniz.

---

## 8. Mağaza kaydı (Store listing)

| Öğe | Şart |
|---|---|
| Uygulama adı | En fazla 30 karakter |
| Kısa açıklama | En fazla 80 karakter |
| Tam açıklama | En fazla 4.000 karakter |
| Uygulama simgesi | 512×512 PNG, 32-bit, en fazla 1 MB |
| Öne çıkan grafik (feature graphic) | 1024×500 JPG ya da PNG |
| Telefon ekran görüntüleri | En az 2 adet (yayınlamak için), ideali 4–8. 16:9 ya da 9:16. |
| Kategori | Oyun → Bulmaca |
| İletişim e-postası | Zorunlu |

Dikkat edilecekler:

- Başlıkta, açıklamada ve görsellerde başka bir oyunun adını ya da logosunu kullanmayın ("2048" dahil). Anahtar kelime doldurmak da politika ihlali.
- Kapalı test için mağaza kaydının tam olması şart değil, ama erken bitirmek iyi olur. Testçiler davet sayfasında bu bilgileri görür.

---

## 9. Test aşamaları (yalnızca kişisel hesap için zorunlu sıra)

### 9.1 Dahili test (internal testing): hemen, kural yok

- 100 kişiye kadar e-posta listesi. İnceleme neredeyse yok, dakikalar içinde yayında.
- Kendi cihazınızda gerçek Play Store kurulumunu test etmek için kullanın.

### 9.2 Kapalı test (closed testing): 12 kişi / 14 gün kuralı

Kural, **13 Kasım 2023'ten sonra açılan kişisel hesaplar** için geçerli:

- Üretime erişim başvurusu yaptığınız anda **en az 12 test kullanıcısının** kapalı teste katılmış (opt-in) olması gerekiyor.
- Bu kişilerin **son 14 gün boyunca kesintisiz** testte kalmış olması gerekiyor.
- 14 günden kısa kalıp ayrılan kişiler sayılmıyor. Ayrılıp geri gelen birinin süresi de kesintisiz sayılmıyor.

Nasıl yapılır:

1. Kapalı test kanalını oluşturun (ör. "Alpha").
2. Test kullanıcılarını bir **Google Grubu** ya da e-posta listesi olarak ekleyin. Google Grubu yönetmesi daha kolay.
3. Kanala bir `.aab` yükleyip sürümü incelemeye gönderin. İlk inceleme birkaç gün sürebilir.
4. Kanal onaylanınca çıkan **katılım (opt-in) bağlantısını** testçilere gönderin. Her testçi:
   - Bağlantıya **Android cihazdaki Google hesabıyla** girer ve "Test kullanıcısı ol" düğmesine basar.
   - Oyunu Play Store'dan indirir.
5. **Yedekli toplayın:** 12 yerine **15–20 kişi** bulun. Biri ayrılırsa ya da hesabı karışırsa süre tehlikeye girer.
6. **Gerçek etkileşim sağlayın.** Google "yetersiz test kullanıcısı etkileşimi" gerekçesiyle başvuruyu reddedebiliyor. Bu süreçte:
   - Testçilerden oyunu birkaç gün açmalarını isteyin.
   - Geri bildirim toplayın.
   - En az bir güncelleme yayınlayın. Günlük bulmaca yapısı buna çok uygun: her gün açmaları için doğal bir sebep var.
7. Testçi kaynakları: arkadaşlar, aile, iş arkadaşları, yazılımcı toplulukları, Reddit'teki r/AndroidClosedTesting gibi karşılıklı test toplulukları. Para karşılığı "test kullanıcısı satan" servislerde etkileşim sahte görünebilir, dikkat edin.

### 9.3 Üretime erişim başvurusu

14 gün dolunca Play Console ana sayfasında **"Üretime erişim başvurusu yap"** düğmesi açılır. Üç bölümlük bir anket var:

1. **Kapalı testiniz hakkında:** Testçi bulmak ne kadar kolaydı, testçiler oyunu nasıl kullandı, aldığınız geri bildirimlerin özeti.
2. **Uygulamanız hakkında:** Hedef kitle, oyunun değer önerisi, ilk yıl için beklenen yükleme aralığı. Bu yanıtlar herkese açık gösterilmiyor.
3. **Üretime hazırlık:** Testten sonra neleri değiştirdiniz, oyunun hazır olduğuna nasıl karar verdiniz.

**İpucu:** Test boyunca geri bildirimleri ve yaptığınız değişiklikleri bir dosyada not edin. Anketi doldurmak 15 dakika sürer.

İnceleme genelde **7 gün veya daha az** sürüyor. Reddedilirse genelde gerekçe "daha fazla test" olur. Yeniden test edip tekrar başvurursunuz.

---

## 10. İlk üretim sürümü

1. **Üretim (Production)** kanalında yeni bir sürüm oluşturun. Kapalı testteki `.aab` dosyasını yeniden kullanabilir ya da yenisini yükleyebilirsiniz.
2. **Ülkeleri ve bölgeleri** seçin.
   - Önerim, önce yalnızca Türkiye ya da küçük bir ülke grubuyla yumuşak açılış (soft launch) yapmak. Sunucu yükünü ve metrikleri ölçtükten sonra genişletirsiniz.
3. **Aşamalı dağıtım (staged rollout)** ile başlayın, ör. %20. Çökme oranı iyi giderse %100'e çıkarın.
4. İncelemeye gönderin.
   - İlk üretim incelemesi genelde birkaç saat ile birkaç gün arası sürer. Yeni hesaplarda daha uzun sürebilir.
5. **Yayından sonra:**
   - **Android Vitals**'tan çökme (crash) ve ANR oranlarını izleyin. Kötü eşikler mağaza görünürlüğünü düşürür.
   - Hesabın tekrar "etkin değil" sayılmaması için yılda en az birkaç kez güncelleme yayınlayın ve Play Console'a girin.

---

## 11. Not: Android geliştirici doğrulaması (Play dışı dağıtım)

Google 2026'dan itibaren **Play dışından** (APK ile) dağıtılan uygulamalar için de geliştirici doğrulaması getiriyor:

- Önce Brezilya, Endonezya, Singapur ve Tayland'da başlıyor. 2027'den itibaren dünya geneline yayılacak.
- **Play Console'da doğrulanmış hesaplar için ek bir şey yapmanız gerekmiyor.** Play'den dağıttığınız uygulamalar zaten kapsanıyor.
- Yalnızca APK'yı web sitenizden de dağıtmayı düşünürseniz ilgili hale gelir.
- Arkadaşlarınıza APK göndermek için "sınırlı dağıtım hesabı" adlı ayrı, ücretsiz bir seçenek var (20 cihaza kadar). Ancak Play testi için gereksiz.

---

## Kontrol listesi

**Bu hafta:**

- [x] Hesap türüne karar ver → **kişisel**.
- [x] Geliştirici Google hesabını aç → `burakgul.dev@gmail.com`.
- [ ] 2 adımlı doğrulamayı aç, kurtarma telefonu ve e-postası ekle.
- [x] Marka adını belirle → **GulByte**.
- [x] Alan adını al → `gulbyte.com` (Cloudflare).
- [ ] Cloudflare'de otomatik yenilemenin açık olduğunu kontrol et.
- [x] Cloudflare Email Routing ile `support@gulbyte.com` → `burakgul.dev@gmail.com` yönlendirmesini kur. (Test edildi.)
- [x] gulbyte.com tanıtım sitesini yayınla (EN/TR, `/privacy` ve `/tr/gizlilik`), Search Console'a ekle, Play Console'da web sitesi olarak tanımla.
- [x] Site analitiği: Matomo log analytics (IP kısaltılmış, logrotate ile her gece).
- [ ] Search Console'da `sitemap.xml` gönder.
- [x] Play Console'a kayıt ol, $25'ı kendi adına kayıtlı kartla öde. (27 Kasım 2026, kişisel hesap "GulByte")
- [x] Kimlik, e-posta, telefon ve Android cihaz doğrulamasını tamamla. (27 Kasım 2026, hesap "Create app" aşamasında)
- [x] Tacir durumu beyanını yap → **Trader**. Ad, ev adresi, `support@gulbyte.com` ve telefon, ilk uygulama yayına girince herkese açık görünecek.
- [ ] Test kullanıcısı listesini toplamaya başla (hedef 15–20 kişi, Android kullanan, Gmail adresleri).

**İlk oynanabilir sürümden önce:**

- [x] `applicationId` kesinleştir: **`com.gulbyte.katla`** (2026-11-28). Oyunun görünen adı ayrıca belirlenecek.
- [ ] `targetSdk = 36` ayarla, `.aab` üret, yükleme anahtarını oluşturup yedekle.
- [ ] Oyunun gizlilik politikasını yayınla: `gulbyte.com/<oyun>/privacy` ve `gulbyte.com/tr/<oyun>/gizlilik`. Sitenin kendi sayfası hazır, bu oyuna özel olan. `sitemap.xml`'e de ekle.
- [ ] Hesap silme web sayfasını yayınla (hesap sistemi varsa): `gulbyte.com/<oyun>/delete-account`.
- [ ] Veri güvenliği, içerik derecelendirmesi, hedef kitle ve reklam beyanlarını doldur.
- [ ] Mağaza kaydını hazırla: simge, öne çıkan grafik, en az 2 ekran görüntüsü, açıklamalar.

**Test ve yayın:**

- [ ] Dahili testte kendi cihazında kurulumu doğrula.
- [ ] Kapalı testi başlat, opt-in bağlantısını dağıt, 14 gün boyunca 12+ aktif testçiyi koru.
- [ ] Test sırasında geri bildirimleri ve değişiklikleri not et, en az bir güncelleme yayınla.
- [ ] Üretime erişim başvurusunu yap.
- [ ] Onay gelince yumuşak açılış + aşamalı dağıtım ile yayınla.

**Para kazanmadan önce (IAP ya da reklam içeren ilk sürümden önce):**

- [ ] Dijital Vergi Dairesi'nden 20/B istisna belgesini al. *(Dilekçe 27.11.2026'da gönderildi, yanıt bekleniyor.)*
- [ ] Bankada ayrı bir istisna hesabı (TL) aç.
- [ ] IBAN'ı 1 ay içinde vergi dairesine bildir.
- [ ] Play Console'da satıcı (merchant) hesabını aç. Google ödeme profili kayıt sırasında oluşturuldu (Türkiye, bireysel). Yalnızca istisna hesabının IBAN'ını gir, W-8BEN'i doldur.
- [ ] AdMob ödeme profilini oluştur, aynı istisna IBAN'ını gir, W-8BEN'i doldur.
- [ ] Güncel 20/B sınırını ve şartlarını vergi dairesinden ya da mali müşavirden teyit et.

---

## Kaynaklar

- [Etkin olmayan geliştirici hesaplarının kapatılması](https://support.google.com/googleplay/android-developer/answer/11605267)
- [Play Console'u kullanmaya başlayın (kayıt adımları, $25 ücret)](https://support.google.com/googleplay/android-developer/answer/6112435)
- [Geliştirici hesabı türünü seçme](https://support.google.com/googleplay/android-developer/answer/13634885)
- [Geliştirici kimlik bilgilerini doğrulama](https://support.google.com/googleplay/android-developer/answer/10841920)
- [Yeni kişisel hesaplar için test gereksinimleri (12 testçi / 14 gün)](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Tacir durumu beyanı](https://support.google.com/googleplay/android-developer/answer/17594752)
- [Geliştirici ve satıcı kaydı için desteklenen konumlar](https://support.google.com/googleplay/android-developer/answer/9306917)
- [Hedef API düzeyi gereksinimleri](https://developer.android.com/google/play/requirements/target-sdk)
- [Hedef API düzeyi (Play Console Yardım)](https://support.google.com/googleplay/android-developer/answer/11926878)
- [16 KB sayfa boyutu desteği](https://developer.android.com/guide/practices/page-sizes)
- [Android geliştirici doğrulaması](https://developer.android.com/developer-verification/guides)
- [318 Seri No.lu GVK Genel Tebliği (20/B uygulaması, İSMMMO kopyası)](https://ismmmo.org.tr/dosya/3036/Mevzuat-Dosya/12012022-318nolu-genel-teblig.pdf)
- [Dijital Vergi Dairesi (istisna belgesi ve IBAN bildirimi dilekçeleri)](https://dijital.gib.gov.tr)
- [GVK mükerrer 20/B: mobil uygulama gelirleri 2026 (ikincil kaynak)](https://evrenozmen.com.tr/mobil-uygulama-vergi-muafiyeti-2026)
- [2026 20/B kazanç sınırı (ikincil kaynak)](https://musavirlerkulubu.com.tr/makale/2026-gvk-mukerrer-20b-istisnasi-5300000-tl-kazanc-siniri-rehberi)
- [20/B başvuru adımları (ikincil kaynak)](https://www.antikteknoloji.com/blog/mobil-uygulama-gelistirici-vergi-20b-istisnasi)
- [Politika ihlali nedeniyle sonlandırılan hesaplar (fark için)](https://support.google.com/googleplay/android-developer/answer/2491922)
- [Topluluk yanıtı: kapanan hesap yerine yeni hesap açma](https://support.google.com/googleplay/android-developer/thread/474787923/how-do-i-add-a-new-developer-account-in-my-play-console-when-my-old-account-was-closed?hl=en)
