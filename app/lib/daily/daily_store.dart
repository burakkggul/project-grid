import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Cihazda saklanan günlük deneme (GDD 02 §1 "devam etme", 05 §7).
///
/// Uygulama kapanırsa oyun kaldığı yerden sürer; gönderim çevrimdışıyken
/// bekler. Yalnızca son gün tutulur.
class DailyEntry {
  const DailyEntry({
    required this.date,
    required this.puzzleNo,
    required this.rule,
    required this.puzzle,
    this.moves = '',
    this.durationMs = 0,
    this.result,
  });

  /// UTC günü, `YYYY-MM-DD`.
  final String date;
  final int puzzleNo;
  final String rule;

  /// Sunucudan gelen tam bulmaca (seed dahil).
  final Map<String, Object?> puzzle;
  final String moves;
  final int durationMs;

  /// Sunucunun gönderim yanıtı. `null`: henüz gönderilmedi.
  final Map<String, Object?>? result;

  bool get submitted => result != null;

  DailyEntry copyWith({
    String? moves,
    int? durationMs,
    Map<String, Object?>? result,
  }) => DailyEntry(
    date: date,
    puzzleNo: puzzleNo,
    rule: rule,
    puzzle: puzzle,
    moves: moves ?? this.moves,
    durationMs: durationMs ?? this.durationMs,
    result: result ?? this.result,
  );

  Map<String, Object?> toJson() => {
    'date': date,
    'puzzleNo': puzzleNo,
    'rule': rule,
    'puzzle': puzzle,
    'moves': moves,
    'durationMs': durationMs,
    'result': result,
  };

  factory DailyEntry.fromJson(Map<String, Object?> j) => DailyEntry(
    date: j['date']! as String,
    puzzleNo: (j['puzzleNo']! as num).toInt(),
    rule: j['rule']! as String,
    puzzle: (j['puzzle']! as Map).cast<String, Object?>(),
    moves: j['moves'] as String? ?? '',
    durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
    result: (j['result'] as Map?)?.cast<String, Object?>(),
  );
}

class DailyStore {
  DailyStore(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'daily.current';

  DailyEntry? read() {
    final text = _prefs.getString(_key);
    if (text == null) return null;
    try {
      return DailyEntry.fromJson(jsonDecode(text) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }

  Future<void> write(DailyEntry entry) =>
      _prefs.setString(_key, jsonEncode(entry.toJson()));
}
