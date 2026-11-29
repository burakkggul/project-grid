/// `engine generate` sözleşmesi: bir günün bulmacasını üretir (GDD 02 §2).
///
/// Günün kuralı `core`'daki haftalık takvimden gelir, sunucu takvimi
/// kendisi bilmez. Seed'i sunucu seçer ve gizli tutar.
///
/// Zorluk botu bulmacayı oynar; zorluk bandın dışındaysa seed'den türetilen
/// sıradaki seed denenir (en fazla [maxAttempts]). Bu yüzden çıktıdaki
/// bulmacanın seed'i girdidekinden farklı olabilir.
library;

import 'dart:convert';

import 'package:core/core.dart';

import 'difficulty.dart';

/// [date]: `YYYY-MM-DD` (UTC günü). [seed]: uint32.
///
/// Çıktı tek satır JSON:
/// `{"date": "...", "rule": "walls", "puzzle": {...},
///   "difficulty": {"median": ..., "reference": ..., "accepted": true},
///   "attempts": 1}`.
/// [runs]: bulmaca başına bot oyunu (testlerde az).
/// Hatalı girdide [FormatException].
String generateDaily({required String date, required int seed, int runs = 50}) {
  final day = _parseDate(date);
  if (seed < 0 || seed > 0xFFFFFFFF) {
    throw FormatException('seed 0 ile 4294967295 arasında olmalı', '$seed');
  }
  if (runs < 1) throw FormatException('runs en az 1 olmalı', '$runs');
  final rule = DailyRule.forDate(day);
  // Sonraki seed'ler girdiden deterministik türetilir: aynı girdi aynı
  // bulmacayı verir.
  final next = Mulberry32(seed ^ 0x27D4EB2F);
  var candidate = seed;
  ({Puzzle puzzle, Difficulty difficulty})? best;
  var attempts = 0;
  while (attempts < maxAttempts) {
    attempts++;
    final puzzle = buildPuzzle(candidate, rule);
    final d = checkDifficulty(puzzle, rule, runs: runs);
    if (best == null || d.distance < best.difficulty.distance) {
      best = (puzzle: puzzle, difficulty: d);
    }
    if (d.accepted) break;
    candidate = next.next();
  }
  return jsonEncode({
    'date': date,
    'rule': rule.name,
    'puzzle': best!.puzzle.toJson(),
    'difficulty': best.difficulty.toJson(),
    'attempts': attempts,
  });
}

DateTime _parseDate(String text) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (m == null) throw FormatException('tarih YYYY-MM-DD olmalı', text);
  final day = DateTime.utc(
    int.parse(m[1]!),
    int.parse(m[2]!),
    int.parse(m[3]!),
  );
  // 2026-02-30 gibi tarihler DateTime'da taşar; geri yazınca fark edilir.
  final back = '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
  if (back != text) throw FormatException('geçersiz tarih', text);
  return day;
}
