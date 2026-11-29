/// `engine verify` sözleşmesi. Spring bu programı `ProcessBuilder` ile çağırır,
/// girdiyi stdin'den verir ve çıktıyı stdout'tan okur (GDD 05 §1).
library;

import 'dart:convert';

import 'package:core/core.dart';

/// Çıkış kodları.
const int exitValid = 0;
const int exitInvalidMoves = 1;
const int exitBadInput = 2;

/// [input]: `{"puzzle": {...}, "moves": "LLUR..."}`
///
/// Dönen [output] her zaman tek satırlık JSON'dur:
/// `{"valid": true, "score": ..., "maxTile": ..., "movesUsed": ...,
///   "stonesBroken": ..., "finished": ...}` veya
/// `{"valid": false, "error": "..."}`.
({int exitCode, String output}) verifyInput(String input) {
  final Puzzle puzzle;
  final String moves;
  try {
    if (jsonDecode(input)
        case {
          'puzzle': final Map<String, Object?> p,
          'moves': final String m
        }) {
      puzzle = Puzzle.fromJson(p);
      moves = m;
    } else {
      throw const FormatException(
          'Girdi {"puzzle": {...}, "moves": "..."} olmalı');
    }
  } on Object catch (e) {
    // JSON, tür veya kural sürümü hatası: hepsi "hatalı girdi".
    return (
      exitCode: exitBadInput,
      output: jsonEncode({'valid': false, 'error': 'Hatalı girdi: $e'}),
    );
  }
  final result = replay(puzzle, moves);
  return (
    exitCode: result.valid ? exitValid : exitInvalidMoves,
    output: jsonEncode(result.toJson()),
  );
}
