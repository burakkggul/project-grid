import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pratik modunda her günün kuralı için en iyi skor.
abstract class ScoreRecords {
  int best(DailyRule rule);

  /// [score] rekoru geçtiyse kaydeder.
  void submit(DailyRule rule, int score);
}

/// Bellekte tutulan rekorlar. Testler ve kalıcı depo açılamazsa yedek.
class MemoryScoreRecords implements ScoreRecords {
  MemoryScoreRecords([Map<DailyRule, int>? initial]) : _best = {...?initial};

  final Map<DailyRule, int> _best;

  @override
  int best(DailyRule rule) => _best[rule] ?? 0;

  @override
  void submit(DailyRule rule, int score) {
    if (score > best(rule)) _best[rule] = score;
  }
}

/// Cihazda kalıcı rekorlar (shared_preferences).
class PrefsScoreRecords extends MemoryScoreRecords {
  PrefsScoreRecords._(this._prefs, super.initial);

  final SharedPreferences _prefs;

  static String _key(DailyRule rule) => 'practice.best.${rule.name}';

  /// Depo açılamazsa (ör. eklenti yok) bellekteki yedeğe düşer.
  static Future<ScoreRecords> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return PrefsScoreRecords._(prefs, {
        for (final r in DailyRule.values) r: ?prefs.getInt(_key(r)),
      });
    } on Object catch (e) {
      debugPrint('Rekorlar yüklenemedi: $e');
      return MemoryScoreRecords();
    }
  }

  @override
  void submit(DailyRule rule, int score) {
    if (score <= best(rule)) return;
    super.submit(rule, score);
    _prefs.setInt(_key(rule), score);
  }
}
