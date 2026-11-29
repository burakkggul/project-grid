/// Günlük bulmacanın zorluk kontrolü (GDD 02 §2).
///
/// Bot bulmacayı 50 stratejiyle oynar. Skorların medyanı, o kuralın
/// referans medyanının ±%25'i içindeyse bulmaca kabul edilir (açık soru #11,
/// `v0`). Böylece aşırı kolay ya da tıkanan tahtalar elenir.
library;

import 'package:core/core.dart';

import 'bot.dart';

/// Kabul bandı: referansın ±%25'i.
const double difficultyBand = 0.25;

/// En fazla kaç seed denenir. Hiçbiri banda girmezse en yakını seçilir.
const int maxAttempts = 20;

/// Kural başına referans medyan (`v0`).
///
/// Kalibrasyon 2026-11-29: her kural için 40 seed, karışık gün için 300 seed
/// (kural çiftine göre gruplanmış), seed başına 50 bot oyunu, medyanların
/// medyanı. Kurallar ya da bot değişirse yeniden hesaplanmalı. İleride
/// sunucu geçmiş günlerin oyuncu skorlarından besleyebilir.
const Map<String, int> referenceMedians = {
  'classic': 636,
  'walls': 575,
  'multiplier': 1374,
  'stones': 762,
  'joker': 889,
  'bigBoard': 1229,
  'mixed:joker+stones': 1078,
  'mixed:multiplier+walls': 1356,
  'mixed:stones+walls': 794,
  'mixed:multiplier+stones': 1692,
  'mixed:joker+multiplier': 2145,
  'mixed:joker+walls': 776,
};

/// Referans anahtarı: kural adı; karışık günde etkin kural çifti.
String referenceKey(Puzzle puzzle, DailyRule rule) {
  if (rule != DailyRule.mixed) return rule.name;
  final names = puzzle.rules.map((r) => r.name).toList()..sort();
  return 'mixed:${names.join('+')}';
}

/// Zorluk kontrolünün sonucu.
class Difficulty {
  const Difficulty({
    required this.median,
    required this.reference,
    required this.accepted,
  });

  final int median;
  final int reference;
  final bool accepted;

  /// Referanstan göreli uzaklık (0,1 = %10).
  double get distance => (median - reference).abs() / reference;

  Map<String, Object?> toJson() => {
        'median': median,
        'reference': reference,
        'accepted': accepted,
      };
}

Difficulty checkDifficulty(Puzzle puzzle, DailyRule rule, {int runs = 50}) {
  final reference = referenceMedians[referenceKey(puzzle, rule)]!;
  final median = rate(puzzle, runs: runs).median;
  return Difficulty(
    median: median,
    reference: reference,
    accepted: (median - reference).abs() <= reference * difficultyBand,
  );
}
