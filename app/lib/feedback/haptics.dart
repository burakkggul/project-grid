import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hamle başına tek titreşim (GDD 04 §3).
///
/// Android'de motor `katla/haptics` kanalıyla doğrudan, süre ve güç
/// verilerek sürülür. Flutter'ın `HapticFeedback`'i sistemin hazır dokunma
/// efektlerini kullanıyor; HyperOS'ta (POCO X6 Pro) bunlar hissedilmiyordu.
/// Diğer platformlarda `HapticFeedback` yedeği kullanılır.
abstract final class Haptics {
  static const _channel = MethodChannel('katla/haptics');

  static void onMove(MoveOutcome outcome) {
    if (!outcome.valid) return; // Geçersiz hamlede titreşim yok.
    _play(patternFor(outcome));
  }

  /// Kişisel rekor geçildiği an (rozetle birlikte).
  static void record() => _play(HapticPattern.record);

  /// Zamana karşı: son 10 saniyede her saniye hafif kalp atışı.
  static void timeTick() => _play(HapticPattern.pulse);

  /// Zamana karşı: süre doldu.
  static void timeUp() => _play(HapticPattern.gameOver);

  /// Hamlenin titreşim deseni. En güçlü olay seçilir (GDD 04 §3.1 ilke 2).
  @visibleForTesting
  static HapticPattern patternFor(MoveOutcome outcome) {
    final game = outcome.game;
    if (game.isOver) return HapticPattern.gameOver;
    final best = outcome.merges.fold(
      0,
      (m, e) => e.result.value > m ? e.result.value : m,
    );
    if (best >= 1024) return HapticPattern.earthquake;
    if (outcome.stoneHits.any((h) => h.broken)) return HapticPattern.crumble;
    if (outcome.combo >= 2) return HapticPattern.combo(outcome.combo);
    if (outcome.merges.any((m) => m.points > m.result.value)) {
      return HapticPattern.heartbeat;
    }
    if (best >= 128) return HapticPattern.thump;
    // Son 3 hamle: gerilim için hafif kalp atışı.
    if (game.movesLeft <= 3) return HapticPattern.pulse;
    if (best > 0) return HapticPattern.merge(best);
    return HapticPattern.tick;
  }

  static Future<void> _play(HapticPattern p) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      await p.fallback();
      return;
    }
    try {
      await _channel.invokeMethod<void>('play', {
        'timings': p.timings,
        'amplitudes': p.amplitudes,
      });
    } on MissingPluginException {
      await p.fallback(); // Testler ve kanalın olmadığı ortamlar.
    } on PlatformException catch (e) {
      debugPrint('Titreşim çalınamadı: $e');
    }
  }
}

/// Titreşim deseni: kapalı/açık adımlar (ms) ve her adımın gücü (0–255).
/// Güç 0 olan adım sessizliktir. Değerler POCO X6 Pro'da denendi:
/// 40 ms / 255 açıkça hissediliyor, sistemin hazır efektleri hissedilmiyor.
class HapticPattern {
  const HapticPattern._(this.timings, this.amplitudes, this.fallback);

  final List<int> timings;
  final List<int> amplitudes;
  final Future<void> Function() fallback;

  /// Toplam süre (ms).
  int get duration => timings.fold(0, (s, t) => s + t);

  // --- Her hamle: çok kısa ve hafif ---------------------------------------

  /// Kayma, birleşme yok.
  static const tick = HapticPattern._(
    [0, 8],
    [0, 70],
    HapticFeedback.selectionClick,
  );

  /// Sakin birleşme (4–64). Güç değerle biraz artar.
  static HapticPattern merge(int value) {
    final step = (log(value) / ln2).round().clamp(2, 6) - 2; // 4 → 0, 64 → 4
    return HapticPattern._(
      const [0, 12],
      [0, 95 + 15 * step],
      HapticFeedback.lightImpact,
    );
  }

  // --- Belirgin anlar ----------------------------------------------------

  /// Canlı birleşme (128–512): güçlü vuruş, ardından sönen yankı.
  static const thump = HapticPattern._(
    [0, 22, 25],
    [0, 230, 70],
    HapticFeedback.mediumImpact,
  );

  /// Kombo: k vuruş (en fazla 4), 74 ms arayla (90 ms'de bir; sakin
  /// kademedeki birleşme notalarıyla aynı aralık), giderek güçlenir.
  static HapticPattern combo(int k) {
    const strength = [120, 170, 215, 255];
    final timings = <int>[0];
    final amplitudes = <int>[0];
    for (var i = 0; i < min(k, 4); i++) {
      if (i > 0) {
        timings.add(74);
        amplitudes.add(0);
      }
      timings.add(16);
      amplitudes.add(strength[i]);
    }
    return HapticPattern._(timings, amplitudes, HapticFeedback.mediumImpact);
  }

  /// ×2'li birleşme: kalp atışı ("lup-dup").
  static const heartbeat = HapticPattern._(
    [0, 22, 85, 34],
    [0, 170, 0, 255],
    HapticFeedback.mediumImpact,
  );

  /// Son 3 hamle: hafif kalp atışı.
  static const pulse = HapticPattern._(
    [0, 16, 80, 22],
    [0, 90, 0, 140],
    HapticFeedback.selectionClick,
  );

  /// Taş kırılması: çatırdayıp ufalanma.
  static const crumble = HapticPattern._(
    [0, 18, 12, 14, 18, 12, 24, 10],
    [0, 255, 0, 190, 0, 140, 0, 80],
    HapticFeedback.heavyImpact,
  );

  // --- Nadir büyük anlar: imza desenler ----------------------------------

  /// 1024+ kare: deprem. Hızla yükselen, titreyerek sönen gürültü (~480 ms).
  static final earthquake = _rumble(steps: 24, peak: 255);

  /// Kişisel rekor: üç yükselen vuruş ve kısa bir sarsıntı.
  static final record = _then(
    const HapticPattern._(
      [0, 18, 60, 20, 50, 24, 40],
      [0, 140, 0, 190, 0, 255, 0],
      HapticFeedback.heavyImpact,
    ),
    _rumble(steps: 10, peak: 230),
  );

  /// Oyun sonu: iki yavaşlayan kalp atışı, ikincisi daha zayıf.
  static const gameOver = HapticPattern._(
    [0, 30, 110, 45, 380, 26, 140, 38],
    [0, 220, 0, 255, 0, 120, 0, 150],
    HapticFeedback.heavyImpact,
  );

  /// 20 ms'lik adımlarla titreyen gürültü. Zarf: hızlı yükseliş, yavaş
  /// sönüş; adımlar arasında sabit (rastgele olmayan) güç dalgalanması.
  static HapticPattern _rumble({required int steps, required int peak}) {
    const jitter = [1.0, 0.55, 0.9, 0.4, 0.8, 0.6, 1.0, 0.45, 0.75, 0.5];
    final timings = <int>[0];
    final amplitudes = <int>[0];
    for (var i = 0; i < steps; i++) {
      final t = i / (steps - 1);
      final envelope = t < 0.2 ? 0.5 + 2.5 * t : 1 - 0.8 * (t - 0.2) / 0.8;
      timings.add(20);
      amplitudes.add(
        (peak * envelope * jitter[i % jitter.length]).round().clamp(40, 255),
      );
    }
    return HapticPattern._(timings, amplitudes, HapticFeedback.heavyImpact);
  }

  /// [a]'nın ardından [b] (b'nin baştaki boş adımı atlanır).
  static HapticPattern _then(HapticPattern a, HapticPattern b) =>
      HapticPattern._(
        [...a.timings, ...b.timings.skip(1)],
        [...a.amplitudes, ...b.amplitudes.skip(1)],
        a.fallback,
      );
}
