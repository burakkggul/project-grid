import 'dart:math';

import 'package:app/board/board_view.dart';
import 'package:app/main.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:app/practice/practice_screen.dart';
import 'package:app/practice/score_flight.dart';
import 'package:app/practice/score_records.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void playToEnd(PracticeController c) {
  for (var i = 0; i < 2000 && !c.game.isOver; i++) {
    c.move(Direction.values[i % Direction.values.length]);
  }
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('puan dökümü', () {
    for (final rule in DailyRule.values) {
      test('$rule: döküm toplamı skora eşit, geri almada da', () {
        final c = PracticeController(random: Random(7), rule: rule);
        addTearDown(c.dispose);
        playToEnd(c);
        expect(c.game.isOver, isTrue);
        expect(c.breakdown.total, c.game.score);
        for (var i = 0; i < 5; i++) {
          c.undo();
          expect(c.breakdown.total, c.game.score);
        }
      });
    }

    test('çarpan gününde ×2 bonusu oluşur', () {
      final c = PracticeController(
        random: Random(3),
        rule: DailyRule.multiplier,
      );
      addTearDown(c.dispose);
      playToEnd(c);
      expect(c.breakdown.marks, greaterThan(0));
    });
  });

  group('rekor', () {
    test('ilk oyunda rekor yok; sonraki oyun öncekine göre ölçülür', () {
      final records = MemoryScoreRecords();
      final c = PracticeController(random: Random(1), records: records);
      addTearDown(c.dispose);
      expect(c.bestBefore, 0);
      playToEnd(c);
      expect(c.isNewRecord, isFalse);
      final first = c.game.score;
      expect(records.best('classic'), first);

      c.newGame();
      expect(c.bestBefore, first);
      expect(c.isNewRecord, isFalse);
    });

    test('rekor kurala göre ayrı tutulur', () {
      final records = MemoryScoreRecords({'classic': 500});
      final c = PracticeController(
        random: Random(1),
        rule: DailyRule.walls,
        records: records,
      );
      addTearDown(c.dispose);
      expect(c.bestBefore, 0);
      c.newGame(DailyRule.classic);
      expect(c.bestBefore, 500);
    });
  });

  testWidgets('Oyun sonunda yeni rekor ve döküm görünür', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final c = PracticeController(
      random: Random(42),
      records: MemoryScoreRecords({'classic': 1}),
    );
    addTearDown(c.dispose);
    await tester.pumpWidget(
      GameApp(
        locale: const Locale('tr'),
        home: PracticeScreen(controller: c),
      ),
    );
    await tester.pumpAndSettle();

    playToEnd(c);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.isNewRecord, isTrue);
    expect(find.text('★ Yeni rekor!'), findsOneWidget);
    expect(find.text('Birleşmeler'), findsOneWidget);
    expect(
      find.text('Kombo bonusu'),
      c.breakdown.combo > 0 ? findsOneWidget : findsNothing,
    );
    expect(find.text('×2 bonusu'), findsNothing);
  });

  testWidgets('Kaydırma skoru canlandırır, testte zamanlayıcı kalmaz', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final c = PracticeController(random: Random(42));
    addTearDown(c.dispose);
    await tester.pumpWidget(GameApp(home: PracticeScreen(controller: c)));
    await tester.pumpAndSettle();

    for (var i = 0; i < 30; i++) {
      final offset = [
        const Offset(-200, 0),
        const Offset(0, -200),
        const Offset(200, 0),
        const Offset(0, 200),
      ][i % 4];
      await tester.drag(find.byType(BoardView), offset);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.game.score, greaterThan(0));
  });

  testWidgets('Puan skor kartına uçar, varınca eklenir', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final c = PracticeController(random: Random(42));
    addTearDown(c.dispose);
    await tester.pumpWidget(GameApp(home: PracticeScreen(controller: c)));
    await tester.pumpAndSettle();

    // Puan getiren ilk kaydırmayı bul.
    var before = 0;
    for (var i = 0; i < 40 && c.game.score == before; i++) {
      before = c.game.score;
      final offset = [
        const Offset(-200, 0),
        const Offset(0, 200),
        const Offset(200, 0),
        const Offset(0, -200),
      ][i % 4];
      await tester.drag(find.byType(BoardView), offset);
      if (c.game.score > before) break;
      await tester.pumpAndSettle();
    }
    final gained = c.game.score - before;
    expect(gained, greaterThan(0));

    // Uçuş sürüyor: "+N" ekranda, skor kartı henüz eski değerde.
    await tester.pump(const Duration(milliseconds: 100));
    final layer = find.byType(ScoreFlightLayer);
    expect(
      find.descendant(of: layer, matching: find.text('+$gained')),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(
      find.descendant(of: layer, matching: find.textContaining('+')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
