import 'dart:math';

import 'package:app/main.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:app/practice/practice_screen.dart';
import 'package:app/practice/score_records.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Elle ilerletilen saat.
class FakeClock {
  Duration now = Duration.zero;
  Duration call() => now;
}

/// Geçerli ilk hamleyi yapar.
MoveOutcome anyMove(PracticeController c) {
  for (final d in Direction.values) {
    final o = c.move(d);
    if (o.valid) return o;
  }
  fail('geçerli hamle yok');
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('zamana karşı denetleyici', () {
    late FakeClock clock;
    late PracticeController c;

    setUp(() {
      clock = FakeClock();
      c = PracticeController(random: Random(5), timed: true, clock: clock.call);
    });
    tearDown(() => c.dispose());

    test('saat ilk hamlede başlar, hamle sınırı yok, geri alma kapalı', () {
      expect(c.timed, isTrue);
      expect(c.rule, DailyRule.classic);
      expect(c.game.moveBudget, timedMoveBudget);
      clock.now = const Duration(seconds: 30);
      expect(c.timeLeft, timedLimit, reason: 'başlamadan süre akmaz');
      expect(c.clockRunning, isFalse);

      anyMove(c);
      expect(c.clockRunning, isTrue);
      expect(c.canUndo, isFalse);
      clock.now += const Duration(seconds: 10);
      expect(c.timeLeft, const Duration(seconds: 80));
    });

    test('süre dolunca oyun biter, hamle kabul edilmez, rekor kaydedilir', () {
      final records = MemoryScoreRecords();
      c.dispose();
      c = PracticeController(
        random: Random(5),
        timed: true,
        clock: clock.call,
        records: records,
      );
      anyMove(c);
      final score = c.game.score;
      clock.now += const Duration(seconds: 200);
      c.tick();
      expect(c.timeUp, isTrue);
      expect(c.isOver, isTrue);
      expect(c.timeLeft, Duration.zero);
      expect(c.move(Direction.left).valid, isFalse);
      expect(c.move(Direction.up).valid, isFalse);
      expect(records.best('classic.timed'), score);
      expect(records.best('classic'), 0, reason: 'rekorlar ayrı');
    });

    test('duraklatınca süre akmaz', () {
      anyMove(c);
      clock.now += const Duration(seconds: 5);
      c.pause();
      clock.now += const Duration(seconds: 60);
      expect(c.timeLeft, const Duration(seconds: 85));
      c.resume();
      clock.now += const Duration(seconds: 5);
      expect(c.timeLeft, const Duration(seconds: 80));
    });

    test('komboda +1 sn, 128+ birleşmede +2 sn', () {
      var combos = 0;
      var big = 0;
      // 128'e ulaşan bir oyun bulana kadar birkaç tohum denenir.
      for (var seed = 0; seed < 40 && (big == 0 || combos == 0); seed++) {
        final g = PracticeController(
          random: Random(seed),
          timed: true,
          clock: clock.call,
        );
        addTearDown(g.dispose);
        for (var i = 0; i < 3000 && !g.isOver; i++) {
          final before = g.timeLeft;
          final count = g.bonusCount;
          // Köşe stratejisi: sol, aşağı ağırlıklı; tıkanınca diğerleri.
          final dir = const [
            Direction.left,
            Direction.down,
            Direction.left,
            Direction.down,
            Direction.right,
            Direction.up,
          ][i % 6];
          final o = g.move(dir);
          if (!o.valid) continue;
          final best = o.merges.fold(0, (m, e) => max(m, e.result.value));
          final gained = g.timeLeft - before;
          if (best >= 128) {
            expect(gained, bigMergeBonus);
            big++;
          } else if (o.combo >= 2) {
            expect(gained, comboBonus);
            combos++;
          } else if (i > 0) {
            expect(gained, Duration.zero);
            expect(g.bonusCount, count);
          }
        }
      }
      expect(combos, greaterThan(0));
      expect(big, greaterThan(0));
    });

    test('süre her kuralla oynanır; yeni oyun sınırı korur', () {
      c.newGame(DailyRule.stones);
      expect(c.timed, isTrue);
      expect(c.rule, DailyRule.stones);
      expect(c.game.rules, contains(Rule.stones));
      expect(c.game.moveBudget, timedMoveBudget);
      expect(c.recordKey, 'stones.timed');

      c.newGame(DailyRule.walls, false);
      expect(c.timed, isFalse);
      expect(c.game.moveBudget, 60);
      expect(c.recordKey, 'walls');

      c.newGame();
      expect(c.timed, isFalse);
      expect(c.rule, DailyRule.walls);
    });
  });

  testWidgets('Menüden süreli Taşlar seçilir, süre dolunca oyun biter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final clock = FakeClock();
    final c = PracticeController(random: Random(42), clock: clock.call);
    addTearDown(c.dispose);
    await tester.pumpWidget(
      GameApp(
        locale: const Locale('tr'),
        home: PracticeScreen(controller: c),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.info_outline_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('90 saniye'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Taşlar'),
      200,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('Taşlar'));
    await tester.pumpAndSettle();

    expect(c.timed, isTrue);
    expect(c.rule, DailyRule.stones);
    expect(find.text('Pratik · Taşlar'), findsOneWidget);
    expect(find.text('SÜRE'), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);
    expect(find.text('Süre ilk kaydırmanla başlar'), findsOneWidget);
    expect(find.text('Kural: Taşlar'), findsOneWidget);

    anyMove(c);
    clock.now += const Duration(seconds: 85);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('0:05'), findsOneWidget);
    expect(find.text('5 sn kaldı'), findsOneWidget);

    clock.now += const Duration(seconds: 10);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(c.timeUp, isTrue);
    expect(find.text('Oyun bitti · Süre doldu'), findsOneWidget);
    expect(find.text('Yeni oyun'), findsOneWidget);
    // Oyun sonunda geri al düğmesi yok (alttaki pasif "Geri al" hariç).
    expect(find.text('Geri al'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
