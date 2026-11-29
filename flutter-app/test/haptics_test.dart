import 'package:app/feedback/haptics.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tahtayı sola kaydırır ve hamlenin desenini döner.
HapticPattern left(String board, {int moveBudget = 60, Set<Rule>? rules}) {
  final game = Game.fromBoard(
    Board.parse(board),
    seed: 1,
    moveBudget: moveBudget,
    rules: rules ?? const {},
  );
  final out = game.move(Direction.left);
  expect(out.valid, isTrue);
  return Haptics.patternFor(out);
}

const _rest = ' / _ _ _ _ / _ _ _ _ / _ _ _ 2';

void main() {
  group('olay → desen', () {
    test('kayma', () => expect(left('_ 2 _ _$_rest'), HapticPattern.tick));
    test('sakin birleşme kısa ve hafif', () {
      final p = left('8 8 _ _$_rest');
      expect(p.duration, lessThanOrEqualTo(15));
      expect(p.amplitudes.reduce((a, b) => a > b ? a : b), lessThan(200));
    });
    test('128+', () => expect(left('64 64 _ _$_rest'), HapticPattern.thump));
    test('1024+ deprem', () {
      expect(left('512 512 _ _$_rest'), HapticPattern.earthquake);
    });
    test('×2 işaretli birleşme kalp atışı', () {
      expect(left('4x 4 _ _$_rest'), HapticPattern.heartbeat);
    });
    test('kombo k vuruş', () {
      final p = left('2 2 4 4$_rest');
      expect(p.amplitudes.where((a) => a > 0), hasLength(2));
    });
    test('son 3 hamlede hafif kalp atışı', () {
      final game = Game.fromBoard(
        Board.parse('8 8 _ _$_rest'),
        seed: 1,
        moveBudget: 4,
      );
      expect(
        Haptics.patternFor(game.move(Direction.left)),
        HapticPattern.pulse,
      );
    });
    test('oyun sonu', () {
      final game = Game.fromBoard(
        Board.parse('2 2 _ _$_rest'),
        seed: 1,
        moveBudget: 1,
      );
      expect(
        Haptics.patternFor(game.move(Direction.left)),
        HapticPattern.gameOver,
      );
    });
  });

  group('desenler geçerli', () {
    final all = {
      'tick': HapticPattern.tick,
      'merge4': HapticPattern.merge(4),
      'merge64': HapticPattern.merge(64),
      'thump': HapticPattern.thump,
      'combo2': HapticPattern.combo(2),
      'combo9': HapticPattern.combo(9),
      'heartbeat': HapticPattern.heartbeat,
      'pulse': HapticPattern.pulse,
      'crumble': HapticPattern.crumble,
      'earthquake': HapticPattern.earthquake,
      'record': HapticPattern.record,
      'gameOver': HapticPattern.gameOver,
    };
    for (final MapEntry(key: name, value: p) in all.entries) {
      test(name, () {
        expect(p.timings.length, p.amplitudes.length);
        expect(p.timings.first, 0, reason: 'hemen başlar');
        expect(p.timings.every((t) => t >= 0), isTrue);
        expect(p.amplitudes.every((a) => a >= 0 && a <= 255), isTrue);
        expect(p.amplitudes.any((a) => a > 0), isTrue);
        expect(p.duration, lessThanOrEqualTo(800));
      });
    }
    test('kombo en fazla 4 vuruş', () {
      expect(
        HapticPattern.combo(9).amplitudes.where((a) => a > 0),
        hasLength(4),
      );
    });
  });
}
