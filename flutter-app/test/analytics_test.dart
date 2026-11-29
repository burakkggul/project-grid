import 'dart:math';

import 'package:app/analytics/analytics.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<AnalyticsEvent> events;

  setUp(() {
    events = [];
    Analytics.enabled.value = true;
    Analytics.sink = events.add;
  });
  tearDown(() => Analytics.sink = null);

  List<String> actions() => [for (final e in events) e.action];
  AnalyticsEvent one(String action) =>
      events.singleWhere((e) => e.action == action);

  /// Oyun bitene kadar oynar.
  void playOut(PracticeController c) {
    var i = 0;
    while (!c.isOver) {
      c.move(Direction.values[i++ % 4]);
    }
  }

  test('oyun başlangıcı mod adıyla', () {
    PracticeController(random: Random(1), rule: DailyRule.stones);
    expect(events, [
      (category: 'practice', action: 'start', name: 'stones', value: null),
    ]);
  });

  test('oyun sonu: skor, en büyük kare, hamle, süre, bitiş nedeni', () {
    final c = PracticeController(random: Random(1));
    playOut(c);
    expect(one('complete').value, c.game.score);
    expect(one('complete').name, 'classic');
    expect(one('max_tile').value, c.game.maxTile);
    expect(one('moves').value, c.game.movesUsed);
    expect(actions(), containsAll(['seconds', 'undos', 'end_reason']));
    final reason = c.game.movesLeft <= 0 ? 'budget' : 'stuck';
    expect(one('end_reason').name, 'classic.$reason');
    expect(actions(), isNot(contains('record')));
  });

  test('süreli oyunda süre dolunca bitiş nedeni zaman', () {
    var now = Duration.zero;
    final c = PracticeController(
      random: Random(1),
      timed: true,
      clock: () => now,
    );
    c.move(Direction.left);
    if (!c.game.canMove(Direction.left)) c.move(Direction.right);
    now = const Duration(minutes: 5);
    c.tick();
    expect(c.timeUp, isTrue);
    expect(one('end_reason').name, 'classic.timed.time');
    c.dispose();
  });

  test('yarım bırakılan oyun: hamle sayısıyla', () {
    final c = PracticeController(random: Random(1));
    var moved = 0;
    for (final d in Direction.values) {
      if (c.move(d).valid) moved++;
    }
    c.newGame(DailyRule.walls);
    expect(one('abandon').name, 'classic');
    expect(one('abandon').value, moved);
    expect(events.last.name, 'walls');
  });

  test('hiç oynanmadan değiştirilen oyun bırakma sayılmaz', () {
    PracticeController(random: Random(1)).newGame();
    expect(actions(), ['start', 'start']);
  });

  test('geri alma sayılır', () {
    final c = PracticeController(random: Random(1));
    for (final d in Direction.values) {
      if (c.move(d).valid) break;
    }
    c.undo();
    expect(one('undo').name, 'classic');
  });

  test('kapalıyken olay gitmez, kapatma ve açma bildirilir', () {
    Analytics.setEnabled(false);
    PracticeController(random: Random(1));
    Analytics.setEnabled(true);
    expect(events, [
      (category: 'settings', action: 'analytics', name: 'off', value: null),
      (category: 'settings', action: 'analytics', name: 'on', value: null),
    ]);
  });
}
