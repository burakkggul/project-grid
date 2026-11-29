/// `engine generate` sözleşmesi: bir günün bulmacasını üretir (GDD 02 §2).
///
/// Günün kuralı `core`'daki haftalık takvimden gelir, sunucu takvimi
/// kendisi bilmez. Seed'i sunucu seçer ve gizli tutar.
///
/// Zorluk doğrulama botu sonra eklenecek: o zaman bu komut seed'i reddedip
/// başka seed deneyebilecek. Çıktı biçimi değişmez.
library;

import 'dart:convert';

import 'package:core/core.dart';

/// [date]: `YYYY-MM-DD` (UTC günü). [seed]: uint32.
///
/// Çıktı tek satır JSON: `{"date": "...", "rule": "walls", "puzzle": {...}}`.
/// Hatalı girdide [FormatException].
String generateDaily({required String date, required int seed}) {
  final day = _parseDate(date);
  if (seed < 0 || seed > 0xFFFFFFFF) {
    throw FormatException('seed 0 ile 4294967295 arasında olmalı', '$seed');
  }
  final rule = DailyRule.forDate(day);
  return jsonEncode({
    'date': date,
    'rule': rule.name,
    'puzzle': buildPuzzle(seed, rule).toJson(),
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
