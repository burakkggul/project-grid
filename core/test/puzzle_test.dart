import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  group('JSON', () {
    test('gidiş-dönüş', () {
      final p = buildPuzzle(2891736401, DailyRule.mixed);
      final back = Puzzle.fromJson(p.toJson());
      expect(back.toJson(), p.toJson());
    });

    test('GDD 01 §1 örneği okunur', () {
      final p = Puzzle.fromJson({
        'seed': 2891736401,
        'size': 4,
        'moveBudget': 60,
        'rules': ['walls'],
        'walls': [
          [1, 2],
          [2, 1],
        ],
        'stones': <Object?>[],
        'rulesetVersion': 1,
      });
      expect(p.rules, {Rule.walls});
      expect(p.walls, [(row: 1, col: 2), (row: 2, col: 1)]);
    });

    test('desteklenmeyen kural sürümü açık bir hatayla reddedilir', () {
      expect(() => Puzzle.fromJson({'seed': 1, 'rulesetVersion': 2}),
          throwsUnsupportedError);
    });

    test('bilinmeyen kural reddedilir', () {
      expect(
          () => Puzzle.fromJson({
                'seed': 1,
                'rules': ['lava'],
                'rulesetVersion': 1
              }),
          throwsFormatException);
    });

    test('tahta dışındaki ya da çakışan hücreler reddedilir', () {
      expect(() => Puzzle(seed: 1, walls: [(row: 4, col: 0)]),
          throwsArgumentError);
      expect(
          () => Puzzle(
              seed: 1, walls: [(row: 1, col: 1)], stones: [(row: 1, col: 1)]),
          throwsArgumentError);
    });
  });

  group('günün kuralı takvimi (§8)', () {
    test('23–29 Kasım 2026: Pazartesi klasik … Pazar karışık', () {
      expect([
        for (var d = 23; d <= 29; d++)
          DailyRule.forDate(DateTime.utc(2026, 11, d))
      ], DailyRule.values);
    });

    test('tahta ve bütçe', () {
      expect((DailyRule.bigBoard.size, DailyRule.bigBoard.moveBudget), (5, 90));
      expect((DailyRule.mixed.size, DailyRule.mixed.moveBudget), (4, 70));
      expect((DailyRule.walls.size, DailyRule.walls.moveBudget), (4, 60));
    });
  });

  group('buildPuzzle', () {
    test('aynı seed aynı bulmacayı verir', () {
      for (final rule in DailyRule.values) {
        expect(buildPuzzle(5, rule).toJson(), buildPuzzle(5, rule).toJson());
      }
    });

    test('duvarlar: merkez 2×2 bölgeden 2 farklı hücre', () {
      const center = {
        (row: 1, col: 1),
        (row: 1, col: 2),
        (row: 2, col: 1),
        (row: 2, col: 2)
      };
      for (var seed = 0; seed < 200; seed++) {
        final p = buildPuzzle(seed, DailyRule.walls);
        expect(p.walls, hasLength(2));
        expect(p.walls.toSet(), hasLength(2));
        expect(center.containsAll(p.walls), isTrue);
      }
    });

    test('taşlar: 2 başlangıç taşı', () {
      final p = buildPuzzle(5, DailyRule.stones);
      expect(p.rules, {Rule.stones});
      expect(p.stones, hasLength(2));
    });

    test('karışık: 4 kuraldan 2 farklı kural, hepsi zamanla çıkar', () {
      final seen = <Rule>{};
      for (var seed = 0; seed < 200; seed++) {
        final p = buildPuzzle(seed, DailyRule.mixed);
        expect(p.rules, hasLength(2));
        expect(p.moveBudget, 70);
        expect(p.walls.isNotEmpty, p.rules.contains(Rule.walls));
        expect(p.stones.isNotEmpty, p.rules.contains(Rule.stones));
        seen.addAll(p.rules);
      }
      expect(seen, Rule.values.toSet());
    });

    test('büyük tahta: 5×5, 90 hamle, kural yok', () {
      final p = buildPuzzle(5, DailyRule.bigBoard);
      expect((p.size, p.moveBudget), (5, 90));
      expect(p.rules, isEmpty);
    });
  });
}
