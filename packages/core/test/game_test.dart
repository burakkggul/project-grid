import 'package:core/core.dart';
import 'package:test/test.dart';

Pos _p(int row, int col) => (row: row, col: col);

void main() {
  group('tek hamle, elle hesaplanmış (seed 1)', () {
    // Seed 1 için JS referansından: ilk Q = 2693262067 (%100 = 67 → kare 2),
    // ilk P = 814657751 (%15 = 11).
    final game = Game.fromBoard(
      Board.parse('2 2 _ _ / _ _ _ _ / _ _ _ _ / _ _ _ _'),
      seed: 1,
    );
    final out = game.move(Direction.left);

    test('hamle geçerli, skor 4', () {
      expect(out.valid, isTrue);
      expect(out.moveScore, 4);
      expect(out.game.score, 4);
      expect(out.game.movesUsed, 1);
    });

    test('yeni 2, boş hücrelerin 11. sırasına, yani (3,0)a düşer', () {
      // Hamleden sonra boş hücreler: (0,1) (0,2) (0,3) | (1,0)…(1,3) | (2,0)…(2,3) | (3,0) …
      expect(out.spawn!.index, 0);
      expect(out.spawn!.cell, const Tile(2));
      expect(out.spawn!.at, _p(3, 0));
      expect(
          out.game.board, Board.parse('4 _ _ _ / _ _ _ _ / _ _ _ _ / 2 _ _ _'));
      expect(out.game.spawnIndex, 1);
    });
  });

  test(
      'Game.start: duvar, taş ve iki başlangıç karesi (seed 1, elle hesaplanmış)',
      () {
    // P[0] = 814657751 % 16 = 7 → (1,3). P[1] = 1364887502 % 15 = 2 → (0,2).
    final game = Game.start(Puzzle(seed: 1));
    expect(game.board, Board.parse('_ _ 2 _ / _ _ _ 2 / _ _ _ _ / _ _ _ _'));
    expect(game.spawnIndex, 2);
    expect(game.isOver, isFalse);

    final withItems = Game.start(Puzzle(
      seed: 1,
      rules: {Rule.walls, Rule.stones},
      walls: [_p(1, 1), _p(2, 2)],
      stones: [_p(0, 0)],
    ));
    expect(withItems.board.at(_p(1, 1)), wall);
    expect(withItems.board.at(_p(2, 2)), wall);
    expect(withItems.board.at(_p(0, 0)), const Stone());
  });

  group('geçersiz hamle', () {
    final game = Game.fromBoard(Board.parse('2 4 / _ _'), seed: 7);
    final out = game.move(Direction.up);

    test('bütçeden düşmez, kare üretmez, skor değişmez', () {
      expect(out.valid, isFalse);
      expect(identical(out.game, game), isTrue);
      expect(out.spawn, isNull);
      expect(game.canMove(Direction.up), isFalse);
      expect(game.canMove(Direction.down), isTrue);
    });
  });

  group('kombo (§5)', () {
    test('iki birleşme: floor(12 × 3 / 2) = 18', () {
      final out = Game.fromBoard(
        Board.parse('2 2 _ _ / 4 4 _ _ / _ _ _ _ / _ _ _ _'),
        seed: 1,
      ).move(Direction.left);
      expect(out.combo, 2);
      expect(out.mergeScore, 18);
    });

    test('dört birleşme: ×2,5', () {
      final out = Game.fromBoard(
        Board.parse('2 2 _ _ / 2 2 _ _ / 2 2 _ _ / 2 2 _ _'),
        seed: 1,
      ).move(Direction.left);
      expect(out.combo, 4);
      expect(out.mergeScore, 16 * 5 ~/ 2); // 40
    });
  });

  group('taş hasarı (§6)', () {
    test('birleşmeye komşu taş 1 can kaybeder', () {
      final out = Game.fromBoard(
        Board.parse('_ _ _ _ / 2 2 _ _ / S _ _ _ / _ _ _ _'),
        seed: 1,
      ).move(Direction.left);
      expect(out.stoneHits.single.at, _p(2, 0));
      expect(out.stoneHits.single.broken, isFalse);
      expect(out.game.board.at(_p(2, 0)), const Stone(1));
      expect(out.stoneBonus, 0);
    });

    test('canı 1 olan taş kırılır, +32 kombo çarpanına girmez', () {
      final out = Game.fromBoard(
        Board.parse('S1 2 2 _ / 2 2 _ _ / _ _ _ _ / _ _ _ _'),
        seed: 1,
      ).move(Direction.left);
      // Birleşmeler (0,1)=4 ve (1,0)=4, ikisi de (0,0)daki taşa komşu.
      expect(out.combo, 2);
      expect(out.mergeScore, 12);
      expect(out.stoneBonus, 32);
      expect(out.moveScore, 44);
      expect(out.game.stonesBroken, 1);
      expect(out.game.board.at(_p(0, 0)), isNot(isA<Stone>()));
    });

    test('iki birleşmeye komşu taş bile tek can kaybeder', () {
      final out = Game.fromBoard(
        Board.parse('S 2 2 _ / 2 2 _ _ / _ _ _ _ / _ _ _ _'),
        seed: 1,
      ).move(Direction.left);
      expect(out.game.board.at(_p(0, 0)), const Stone(1));
      expect(out.stoneHits, hasLength(1));
    });

    test('çapraz komşu hasar almaz', () {
      final out = Game.fromBoard(
        Board.parse('_ _ _ _ / 4 2 2 _ / S _ _ _ / _ _ _ _'),
        seed: 1,
      ).move(Direction.left);
      // Birleşim (1,1)de; taş kenarda (2,0)da kalır, birleşime çaprazdır.
      expect(out.merges.single.at, _p(1, 1));
      expect(out.stoneHits, isEmpty);
    });

    test('taş kayar ama birleşmez (örnek 8 tam tahtada)', () {
      final out = Game.fromBoard(
        Board.parse('_ 2 S 2 / _ _ _ _ / _ _ _ _ / _ _ _ _'),
        seed: 1,
      ).move(Direction.left);
      expect(out.valid, isTrue);
      expect(out.moveScore, 0);
      expect(out.steps.map((s) => s.cell),
          [const Tile(2), const Stone(), const Tile(2)]);
    });
  });

  group('kare üretimi (§7.2)', () {
    test('2/4 olasılığı: u % 100 < 10 ise 4', () {
      expect(spawnContent(0, 9, const {}), const Tile(4));
      expect(spawnContent(0, 10, const {}), const Tile(2));
      expect(spawnContent(0, 1234567809, const {}), const Tile(4));
    });

    test('özel yuvalar', () {
      expect(spawnContent(14, 50, {Rule.stones}), const Stone());
      expect(spawnContent(11, 50, {Rule.joker}), joker);
      expect(
          spawnContent(7, 50, {Rule.multiplier}), const Tile(2, marked: true));
      expect(
          spawnContent(7, 5, {Rule.multiplier}), const Tile(4, marked: true));
      expect(spawnContent(7, 50, const {}), const Tile(2));
    });

    test('çakışmada öncelik: Taş > Joker > Çarpan', () {
      // j = 59: 59 % 15 = 14 ve 59 % 12 = 11
      expect(spawnContent(59, 50, {Rule.stones, Rule.joker}), const Stone());
      // j = 23: 23 % 12 = 11 ve 23 % 8 = 7
      expect(spawnContent(23, 50, {Rule.joker, Rule.multiplier}), joker);
    });

    test('önizleme (nextCell) gerçekten gelen kareyle aynı', () {
      var game = Game.start(buildPuzzle(2891736401, DailyRule.mixed));
      var checked = 0;
      while (!game.isOver) {
        final expected = game.nextCell;
        final dir = Direction.values.firstWhere(game.canMove);
        final out = game.move(dir);
        expect(out.spawn!.cell, expected);
        game = out.game;
        checked++;
      }
      expect(checked, greaterThan(10));
    });

    test('özel yuva Q akışını kaydırmaz', () {
      // Aynı seed, joker kuralı açık ve kapalı. j = 11 jokerdir, ama j = 12'deki
      // kare iki oyunda da aynı olmalı: joker yuvasında da Q.next() çekilir.
      Cell spawnAt12(Set<Rule> rules) {
        var g = Game.fromBoard(
            Board.parse('2 _ _ _ / _ _ _ _ / _ _ _ _ / _ _ _ _'),
            seed: 99,
            rules: rules,
            moveBudget: 99);
        while (true) {
          final out = g.move(Direction.values.firstWhere(g.canMove));
          if (out.spawn!.index == 11) {
            expect(out.spawn!.cell, rules.isEmpty ? isA<Tile>() : joker);
          }
          if (out.spawn!.index == 12) return out.spawn!.cell;
          g = out.game;
        }
      }

      final q = Mulberry32(99);
      final u12 = [for (var j = 0; j <= 12; j++) q.next()].last;
      final expected = spawnContent(12, u12, const {});
      expect(spawnAt12({Rule.joker}), expected);
      expect(spawnAt12(const {}), expected);
    });
  });

  group('oyun sonu (§9)', () {
    test('hamle bütçesi bitince', () {
      final out = Game.fromBoard(
              Board.parse('2 2 _ _ / _ _ _ _ / _ _ _ _ / _ _ _ _'),
              seed: 1,
              moveBudget: 1)
          .move(Direction.left);
      expect(out.game.isOver, isTrue);
      expect(out.game.movesLeft, 0);
      expect(out.game.move(Direction.right).valid, isFalse);
    });

    test('tıkanınca', () {
      // Tek boş hücre (0,0). Sola kayınca yeni kare (0,3)e düşer; 2 de 4 de
      // komşularıyla (32 ve 512) birleşemez, tahta tıkanır.
      final out = Game.fromBoard(
        Board.parse('_ 8 16 32 / 64 128 256 512 / 8 16 32 64 / 64 128 256 512'),
        seed: 3,
      ).move(Direction.left);
      expect(out.valid, isTrue);
      expect(out.spawn!.at, _p(0, 3));
      expect(out.game.isOver, isTrue);
      expect(out.game.movesLeft, greaterThan(0));
    });
  });
}
