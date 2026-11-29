import 'package:core/core.dart';
import 'package:test/test.dart';

/// Basit, deterministik bir oyuncu: her hamlede en çok puan getiren yönü seçer.
/// Eşitlikte sırayla U, D, L, R.
String _greedyMoves(Puzzle puzzle) {
  var game = Game.start(puzzle);
  final moves = StringBuffer();
  while (!game.isOver) {
    MoveOutcome? best;
    for (final d in Direction.values) {
      final out = game.move(d);
      if (out.valid && (best == null || out.moveScore > best.moveScore)) {
        best = out;
      }
    }
    moves.write(best!.direction.code);
    game = best.game;
  }
  return moves.toString();
}

void main() {
  test('her günün kuralında: canlı oyun ile tekrar oynatma aynı sonucu verir',
      () {
    for (final rule in DailyRule.values) {
      for (final seed in [0, 1, 2891736401]) {
        final puzzle = buildPuzzle(seed, rule);
        final moves = _greedyMoves(puzzle);
        final result = replay(puzzle, moves);
        expect(result.valid, isTrue, reason: '$rule $seed: ${result.error}');
        expect(result.game!.isOver, isTrue);
        expect(result.game!.movesUsed, moves.length);
      }
    }
  });

  test('JSON biçimi', () {
    final puzzle = Puzzle(seed: 1);
    final json = replay(puzzle, 'L').toJson();
    expect(json.keys,
        ['valid', 'score', 'maxTile', 'movesUsed', 'stonesBroken', 'finished']);
    expect(json['valid'], isTrue);
    expect(json['movesUsed'], 1);
    expect(json['finished'], isFalse);
  });

  group('geçersiz diziler', () {
    final puzzle = Puzzle(seed: 1); // Başlangıç: '_ _ 2 _ / _ _ _ 2 / …'

    test('bilinmeyen yön', () {
      final r = replay(puzzle, 'LX');
      expect(r.valid, isFalse);
      expect(r.error, contains('Hamle 2'));
    });

    test('geçersiz hamle', () {
      // Oyunu, geçersiz bir yönün bulunduğu ilk duruma kadar oynat,
      // sonra diziye o yönü ekle.
      var game = Game.start(puzzle);
      final moves = StringBuffer();
      while (Direction.values.every(game.canMove)) {
        final out = game.move(Direction.values.firstWhere(game.canMove));
        moves.write(out.direction.code);
        game = out.game;
      }
      final bad = Direction.values.firstWhere((d) => !game.canMove(d));
      final r = replay(puzzle, '$moves${bad.code}');
      expect(r.valid, isFalse);
      expect(r.error,
          contains('Hamle ${moves.length + 1} (${bad.code}) geçersiz'));
    });

    test('oyun bittikten sonra gelen hamle', () {
      final short = Puzzle(seed: 1, moveBudget: 1);
      expect(replay(short, 'L').valid, isTrue);
      final r = replay(short, 'LR');
      expect(r.valid, isFalse);
      expect(r.error, contains('bitti'));
    });
  });
}
