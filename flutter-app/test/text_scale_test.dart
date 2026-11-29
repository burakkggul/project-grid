import 'dart:math';

import 'package:app/board/board_view.dart';
import 'package:app/main.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:app/practice/practice_screen.dart';
import 'package:core/core.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Büyük sistem yazısı (GDD 03 §6): hiçbir şey taşmaz, sayılar bölünmez,
/// tahta küçülmez. Küçük bir telefon ekranında (360×640 dp) denenir.
void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  Future<PracticeController> pump(WidgetTester tester, double scale) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final controller = PracticeController(random: Random(42));
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GameApp(
        locale: const Locale('tr'),
        home: PracticeScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  /// Metin tek satırda ve kesilmeden çizildi mi?
  void expectOneLine(WidgetTester tester, String text) {
    final finder = find.text(text);
    expect(finder, findsOneWidget, reason: text);
    final p = tester.renderObject<RenderParagraph>(finder);
    expect(p.didExceedMaxLines, isFalse, reason: text);
    // Tek satır: yükseklik, satır yüksekliğinin iki katından az.
    final line = p.getFullHeightForCaret(const TextPosition(offset: 0));
    expect(p.size.height, lessThan(line * 2), reason: text);
  }

  for (final scale in const [1.0, 1.3, 2.0]) {
    testWidgets('Yazı ölçeği $scale: taşma yok, tahta tam boy', (tester) async {
      final controller = await pump(tester, scale);
      expect(tester.takeException(), isNull);

      // Tahta ekran genişliğinden (360 − 2×16 kenar) küçülmez.
      expect(tester.getSize(find.byType(BoardView)).width, 328);

      for (final t in const ['SKOR', 'HAMLE', 'SIRADAKİ', '0/60']) {
        expectOneLine(tester, t);
      }

      // Büyük yazıda kural kartı ve ipucu gizlenir; kural adı başlıkta.
      final compact = scale > 1.3;
      expect(find.text('Pratik · Klasik'), findsOneWidget);
      expect(
        find.text('Kural: Klasik'),
        compact ? findsNothing : findsOneWidget,
      );
      expect(
        find.text('Sürpriz yok. Eş kareleri birleştir.'),
        compact ? findsNothing : findsOneWidget,
      );
      expect(
        find.textContaining('Kaydırarak oyna'),
        compact ? findsNothing : findsOneWidget,
      );

      // Oyunu bitir: katman tahtaya sığmalı, sayı bölünmemeli.
      for (var i = 0; i < 2000 && !controller.game.isOver; i++) {
        controller.move(Direction.values[i % Direction.values.length]);
      }
      expect(controller.game.isOver, isTrue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Yeni oyun'), findsOneWidget);
      final board = tester.getRect(find.byType(BoardView));
      final button = tester.getRect(find.text('Yeni oyun'));
      expect(board.contains(button.center), isTrue);
    });
  }

  testWidgets('Karışık günde büyük yazıda etkin kurallar görünür', (
    tester,
  ) async {
    // Yaygın telefon (411×914 dp, Galaxy A53'e yakın). Çok kısa ekranlarda
    // üst alan kaydırılır; orada kartın tamamı görünmeyebilir.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final controller = PracticeController(
      random: Random(1),
      rule: DailyRule.mixed,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      GameApp(
        locale: const Locale('tr'),
        home: PracticeScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final names = find.textContaining(' + ');
    expect(names, findsOneWidget);
    expectOneLine(tester, tester.widget<Text>(names).data!);
    // Kart kesilmeden, tahtanın üstünde tamamen görünür.
    final scroll = tester.getRect(find.byType(SingleChildScrollView));
    final card = tester.getRect(
      find.ancestor(of: names, matching: find.byType(InkWell)),
    );
    expect(card.bottom, lessThanOrEqualTo(scroll.bottom));
  });
}
