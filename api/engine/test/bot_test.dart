import 'package:core/core.dart';
import 'package:engine/bot.dart';
import 'package:engine/difficulty.dart';
import 'package:test/test.dart';

void main() {
  test('aynı bulmaca aynı puanı alır', () {
    final p = buildPuzzle(99, DailyRule.classic);
    expect(rate(p, runs: 10).scores, rate(p, runs: 10).scores);
  });

  test('bot rastgele oynayıştan iyi', () {
    final p = buildPuzzle(5, DailyRule.classic);
    final careless = BotStrategy(
      depth: 1,
      emptyWeight: 0,
      cornerWeight: 0,
      noise: 1,
    );
    final careful = BotStrategy(
      depth: 2,
      emptyWeight: 20,
      cornerWeight: 0.5,
      noise: 0,
    );
    final r1 = [
      for (var i = 0; i < 10; i++) playBot(p, careless, Mulberry32(i))
    ];
    final r2 = [
      for (var i = 0; i < 10; i++) playBot(p, careful, Mulberry32(i))
    ];
    double avg(List<int> l) => l.reduce((a, b) => a + b) / l.length;
    expect(avg(r2), greaterThan(avg(r1)));
  });

  test('her kural ve karışık çift için referans var', () {
    for (final rule in DailyRule.values) {
      for (var s = 0; s < 40; s++) {
        final p = buildPuzzle(s, rule);
        expect(referenceMedians, contains(referenceKey(p, rule)),
            reason: '${rule.name} $s');
      }
    }
  });

  test('bant: referansın ±%25i', () {
    final p = buildPuzzle(7, DailyRule.stones);
    final d = checkDifficulty(p, DailyRule.stones, runs: 20);
    expect(d.reference, referenceMedians['stones']);
    expect(d.accepted, d.distance <= difficultyBand);
  });
}
