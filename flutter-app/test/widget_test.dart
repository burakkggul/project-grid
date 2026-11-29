import 'dart:math';

import 'package:app/board/board_view.dart';
import 'package:core/core.dart';
import 'package:app/main.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:app/practice/practice_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Testte font indirilmez.
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('Pratik ekranı açılır, kaydırma hamle sayar, geri alma çalışır', (
    tester,
  ) async {
    // Telefon ekranı (1080×2340, 3x).
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final controller = PracticeController(random: Random(42));
    await tester.pumpWidget(
      GameApp(home: PracticeScreen(controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.text('0/60'), findsOneWidget);

    // Geçerli bir yön bulana kadar dene.
    for (final offset in const [
      Offset(-200, 0),
      Offset(200, 0),
      Offset(0, -200),
      Offset(0, 200),
    ]) {
      await tester.drag(find.byType(BoardView), offset);
      await tester.pumpAndSettle();
      if (controller.game.movesUsed > 0) break;
    }
    expect(controller.game.movesUsed, 1);
    expect(find.text('1/60'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(controller.game.movesUsed, 0);

    controller.dispose();
  });

  // Regresyon: Türkçede kural menüsü açılmıyordu (MaterialLocalizations yoktu).
  for (final locale in const [Locale('tr'), Locale('en')]) {
    testWidgets('Kural menüsü açılır ve kural seçilir ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final controller = PracticeController(random: Random(42));
      await tester.pumpWidget(
        GameApp(
          locale: locale,
          home: PracticeScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.info_outline_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BottomSheet), findsOneWidget);

      final walls = locale.languageCode == 'tr' ? 'Duvarlar' : 'Walls';
      await tester.tap(find.text(walls).last);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(controller.rule, DailyRule.walls);

      controller.dispose();
    });
  }

  // Regresyon: Türkçede dar "SIRADAKİ" kartında etiket kesiliyordu.
  testWidgets('İstatistik etiketleri dar ekranda kesilmez (tr)', (
    tester,
  ) async {
    // Galaxy A53'ten dar: 360 dp genişlik, büyük sistem yazısı.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final controller = PracticeController(random: Random(42));
    await tester.pumpWidget(
      GameApp(
        locale: const Locale('tr'),
        home: PracticeScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in const ['SKOR', 'HAMLE', 'SIRADAKİ']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
    }

    controller.dispose();
  });
}
