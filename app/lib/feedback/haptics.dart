import 'dart:async';
import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/services.dart';

/// Hamle başına tek titreşim (GDD 04 §3). Şimdilik yalnızca Flutter'ın
/// standart `HapticFeedback` yedekleri kullanılıyor; Android 11+ zengin
/// titreşim ilkelleri (VibrationEffect.Composition) M3'te eklenecek.
abstract final class Haptics {
  static void onMove(MoveOutcome outcome) {
    if (!outcome.valid) return; // Geçersiz hamlede titreşim yok.
    if (outcome.game.isOver) {
      HapticFeedback.heavyImpact();
      return;
    }
    final best = outcome.merges.fold(
      0,
      (m, e) => e.result.value > m ? e.result.value : m,
    );
    // Kombo deseni (GDD 04 §3): k adet hafif vuruş, 50 ms arayla, en fazla 3.
    // Büyük kare (≥128) daha güçlü olay sayılır ve tek vuruşla verilir.
    if (outcome.combo >= 2 && best < 128) {
      _taps(min(outcome.combo, 3), const Duration(milliseconds: 50));
      return;
    }
    // ×2 işaretli birleşme: çift vuruş, 40 ms arayla.
    final marked = outcome.merges.any((m) => m.points > m.result.value);
    if (marked && best < 128) {
      _taps(2, const Duration(milliseconds: 40));
      return;
    }
    if (best >= 1024) {
      HapticFeedback.heavyImpact();
    } else if (best >= 128 || outcome.stoneHits.any((h) => h.broken)) {
      HapticFeedback.mediumImpact();
    } else if (best > 0) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  static void _taps(int count, Duration gap) {
    HapticFeedback.lightImpact();
    for (var i = 1; i < count; i++) {
      Timer(gap * i, HapticFeedback.lightImpact);
    }
  }
}
