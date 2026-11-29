import 'dart:convert';

import 'package:core/core.dart';
import 'package:engine/difficulty.dart';
import 'package:engine/generate.dart';
import 'package:test/test.dart';

void main() {
  Map<String, Object?> gen(String date, int seed, {int runs = 50}) =>
      jsonDecode(generateDaily(date: date, seed: seed, runs: runs))
          as Map<String, Object?>;

  test('kural takvimden; zorluk kontrollü ve deterministik', () {
    // 2026-12-01 Salı: Duvarlar.
    final out = gen('2026-12-01', 42);
    expect(out['date'], '2026-12-01');
    expect(out['rule'], 'walls');
    final puzzle = Puzzle.fromJson(out['puzzle']! as Map<String, Object?>);
    expect(puzzle.toJson(), buildPuzzle(puzzle.seed, DailyRule.walls).toJson());
    final d = out['difficulty']! as Map<String, Object?>;
    expect(d['reference'], referenceMedians['walls']);
    final attempts = out['attempts']! as int;
    expect(d['accepted'] == true || attempts == maxAttempts, isTrue);
    // Aynı girdi, aynı bulmaca.
    expect(generateDaily(date: '2026-12-01', seed: 42),
        generateDaily(date: '2026-12-01', seed: 42));
  });

  test('haftanın her günü kendi kuralı', () {
    final rules = [
      for (var d = 7; d <= 13; d++)
        gen('2026-12-${'$d'.padLeft(2, '0')}', 1, runs: 3),
    ].map((o) => o['rule']);
    // 7 Aralık 2026 Pazartesi.
    expect(rules, DailyRule.values.map((r) => r.name));
  });

  test('hatalı girdi', () {
    for (final date in ['2026-1-01', '2026-02-30', 'dün', '']) {
      expect(
        () => generateDaily(date: date, seed: 1),
        throwsFormatException,
        reason: date,
      );
    }
    expect(
      () => generateDaily(date: '2026-12-01', seed: -1),
      throwsFormatException,
    );
    expect(
      () => generateDaily(date: '2026-12-01', seed: 0x100000000),
      throwsFormatException,
    );
  });
}
