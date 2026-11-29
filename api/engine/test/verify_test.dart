import 'dart:convert';

import 'package:core/core.dart';
import 'package:engine/verify.dart';
import 'package:test/test.dart';

Map<String, Object?> _out(String output) =>
    jsonDecode(output) as Map<String, Object?>;

void main() {
  final puzzle = buildPuzzle(42, DailyRule.walls);
  String input(String moves) =>
      jsonEncode({'puzzle': puzzle.toJson(), 'moves': moves});

  test('geçerli dizi: 0 ve skor', () {
    final moves = 'LURDLURDLRRDD';
    final r = verifyInput(input(moves));
    expect(r.exitCode, exitValid);
    expect(_out(r.output), {
      'valid': true,
      'score': replay(puzzle, moves).game!.score,
      'maxTile': replay(puzzle, moves).game!.maxTile,
      'movesUsed': 13,
      'stonesBroken': 0,
      'finished': false,
    });
  });

  test('değiştirilmiş dizi: 1 ve hata', () {
    // Doğrulanan dizide geçersiz bir hamle bulunana kadar bir hamle ekleriz.
    var game = Game.start(puzzle);
    final moves = StringBuffer();
    while (Direction.values.every(game.canMove)) {
      final out = game.move(Direction.values.firstWhere(game.canMove));
      moves.write(out.direction.code);
      game = out.game;
    }
    final bad = Direction.values.firstWhere((d) => !game.canMove(d)).code;
    final r = verifyInput(input('$moves$bad'));
    expect(r.exitCode, exitInvalidMoves);
    expect(_out(r.output)['valid'], isFalse);
  });

  test('hatalı girdi: 2', () {
    for (final bad in [
      'bu json değil',
      '{"moves": "L"}',
      '{"puzzle": {"seed": 1, "rulesetVersion": 99}, "moves": "L"}',
      '{"puzzle": {"seed": -5, "rulesetVersion": 1}, "moves": "L"}',
    ]) {
      final r = verifyInput(bad);
      expect(r.exitCode, exitBadInput, reason: bad);
      expect(_out(r.output)['valid'], isFalse);
    }
  });
}
