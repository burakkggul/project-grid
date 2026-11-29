/// Hamle dizisini baştan oynatma. Sunucu skoru bununla doğrular
/// (GDD 02 §9, 05 §1).
library;

import 'game.dart';
import 'puzzle.dart';
import 'slide.dart';

class ReplayResult {
  const ReplayResult._({
    required this.valid,
    this.error,
    this.game,
  });

  /// Bütün hamleler geçerliyse `true`.
  final bool valid;

  /// Geçersizse nedeni.
  final String? error;

  /// Oynatma sonundaki durum (geçerliyse).
  final Game? game;

  Map<String, Object?> toJson() => valid
      ? {
          'valid': true,
          'score': game!.score,
          'maxTile': game!.maxTile,
          'movesUsed': game!.movesUsed,
          'stonesBroken': game!.stonesBroken,
          'finished': game!.isOver,
        }
      : {'valid': false, 'error': error};
}

/// [moves] dizisini (`"LLUR…"`) [puzzle] üzerinde oynatır.
///
/// İstemci yalnızca geçerli hamleleri kaydeder. Bu yüzden dizide geçersiz bir
/// hamle ya da oyun bittikten sonra gelen bir hamle varsa sonuç geçersizdir.
ReplayResult replay(Puzzle puzzle, String moves) {
  var game = Game.start(puzzle);
  for (var i = 0; i < moves.length; i++) {
    final code = moves[i];
    final Direction dir;
    try {
      dir = Direction.fromCode(code);
    } on FormatException {
      return ReplayResult._(
          valid: false, error: 'Hamle ${i + 1}: bilinmeyen yön "$code"');
    }
    if (game.isOver) {
      return ReplayResult._(
          valid: false, error: 'Hamle ${i + 1}: oyun zaten bitti');
    }
    final outcome = game.move(dir);
    if (!outcome.valid) {
      return ReplayResult._(
          valid: false, error: 'Hamle ${i + 1} ($code) geçersiz');
    }
    game = outcome.game;
  }
  return ReplayResult._(valid: true, game: game);
}
