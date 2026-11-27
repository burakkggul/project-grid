import 'dart:math';

import 'package:app/board/board_view.dart';
import 'package:app/main.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:app/practice/practice_screen.dart';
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
}
