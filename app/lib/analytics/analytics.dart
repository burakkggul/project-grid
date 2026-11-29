import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:matomo_tracker/matomo_tracker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bir analitik olayı (Matomo event: kategori / eylem / ad / değer).
typedef AnalyticsEvent = ({
  String category,
  String action,
  String? name,
  num? value,
});

/// Kullanım istatistikleri (GDD 06 §5). Kendi Matomo sunucumuza gider.
///
/// Kişisel veri gönderilmez: kullanıcı kimliği yok, ziyaretçi kimliği
/// cihazda üretilen rastgele bir değer. IP, Matomo tarafında anonimleşir.
/// Oyuncu ayarlardan kapatabilir ([enabled]).
///
/// Olaylar Matomo'nun "Olaylar" raporunda kategori ve eyleme göre görünür.
/// Ad, modun rekor anahtarıdır (ör. `classic`, `stones.timed`); değer
/// sayısal ölçüdür (skor, hamle sayısı, saniye). Matomo her ad için
/// ortalama değeri de gösterir.
abstract final class Analytics {
  /// Matomo'daki site ID'si ve izleme adresi.
  static const siteId = '3';
  static const url = 'https://ua.burakgul.com.tr/matomo.php';

  /// İstatistik paylaşımı açık mı. Kullanıcı ayarı; cihazda saklanır.
  static final enabled = ValueNotifier<bool>(true);

  static const _prefsKey = 'settings.analytics';

  static SharedPreferences? _prefs;
  static bool _ready = false;

  /// Hazır olmadan gelen olaylar (ör. ilk oyunun başlangıcı).
  static final List<AnalyticsEvent> _early = [];

  /// Testlerde olayları yakalamak için. Verilirse Matomo'ya gidilmez.
  @visibleForTesting
  static void Function(AnalyticsEvent event)? sink;

  /// Ayarı okur ve Matomo'yu başlatır. Başarısız olursa (ağ yok,
  /// testler) oyun etkilenmez. Olaylar cihazda bekletilir, bağlantı
  /// gelince gönderilir (bir günden eskiler atılır).
  static Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      enabled.value = _prefs!.getBool(_prefsKey) ?? true;
      await MatomoTracker.instance.initialize(
        siteId: siteId,
        url: url,
        dispatchSettings: const DispatchSettings.persistent(),
        // Ziyaretçi kimliği cihazda saklanır, aynı cihaz hep aynı ziyaretçi.
        // Uygulama her açılışta yeni ziyaret başlatmaz: Matomo 30 dakika
        // içindeki açılışları tek ziyarette birleştirir.
        newVisit: false,
        optOut: !enabled.value,
      );
      // Ayar cihazda paketin kendi kaydında da tutulur; bizimkini esas al.
      await MatomoTracker.instance.setOptOut(optOut: !enabled.value);
      _ready = true;
      MatomoTracker.instance.trackPageViewWithName(actionName: 'practice');
      for (final e in _early) {
        _send(e);
      }
    } catch (e) {
      debugPrint('Analitik açılamadı: $e');
    } finally {
      _early.clear();
    }
  }

  static void setEnabled(bool value) {
    // Kapatmadan önce son bir olay: kaç kişinin kapattığını görmek için.
    if (!value) event('settings', 'analytics', name: 'off');
    enabled.value = value;
    _prefs?.setBool(_prefsKey, value);
    if (_ready) unawaited(MatomoTracker.instance.setOptOut(optOut: !value));
    if (value) event('settings', 'analytics', name: 'on');
  }

  static void event(
    String category,
    String action, {
    String? name,
    num? value,
  }) {
    final e = (category: category, action: action, name: name, value: value);
    final test = sink;
    if (test != null) {
      if (enabled.value) test(e);
      return;
    }
    if (!enabled.value) return;
    if (_ready) {
      _send(e);
    } else if (_early.length < 50) {
      _early.add(e);
    }
  }

  static void _send(AnalyticsEvent e) {
    try {
      MatomoTracker.instance.trackEvent(
        eventInfo: EventInfo(
          category: e.category,
          action: e.action,
          name: e.name,
          value: e.value,
        ),
      );
    } catch (err) {
      debugPrint('Analitik olayı gönderilemedi: $err');
    }
  }
}

