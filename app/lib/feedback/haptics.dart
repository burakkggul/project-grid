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
}
