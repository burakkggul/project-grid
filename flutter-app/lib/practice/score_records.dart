import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pratikte her kural ve sınır için en iyi skor. Anahtar: kuralın adı
/// (`DailyRule.name`, ör. `classic`), süreliyse `.timed` ekli.
abstract class ScoreRecords {
  int best(String key);

  /// [score] rekoru geçtiyse kaydeder.
  void submit(String key, int score);
}

/// Bellekte tutulan rekorlar. Testler ve kalıcı depo açılamazsa yedek.
class MemoryScoreRecords implements ScoreRecords {
  MemoryScoreRecords([Map<String, int>? initial]) : _best = {...?initial};

  final Map<String, int> _best;

  @override
  int best(String key) => _best[key] ?? 0;

  @override
  void submit(String key, int score) {
    if (score > best(key)) _best[key] = score;
  }
}

/// Cihazda kalıcı rekorlar (shared_preferences).
class PrefsScoreRecords extends MemoryScoreRecords {
  PrefsScoreRecords._(this._prefs, super.initial);

  final SharedPreferences _prefs;

  static String _prefsKey(String key) => 'practice.best.$key';

  /// Bilinen anahtarlar: her kural, hamle sınırlı ve süreli.
  static final _keys = [
    for (final r in DailyRule.values) ...[r.name, '${r.name}.timed'],
  ];

  /// Depo açılamazsa (ör. eklenti yok) bellekteki yedeğe düşer.
  static Future<ScoreRecords> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return PrefsScoreRecords._(prefs, {
        for (final k in _keys) k: ?prefs.getInt(_prefsKey(k)),
      });
    } on Object catch (e) {
      debugPrint('Rekorlar yüklenemedi: $e');
      return MemoryScoreRecords();
    }
  }

  @override
  void submit(String key, int score) {
    if (score <= best(key)) return;
    super.submit(key, score);
    _prefs.setInt(_prefsKey(key), score);
  }
}
