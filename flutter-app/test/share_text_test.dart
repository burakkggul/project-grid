import 'package:app/daily/daily_store.dart';
import 'package:app/daily/share_text.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Oyun bitene kadar oynanan dizi.
String playOut(Puzzle puzzle) {
  var game = Game.start(puzzle);
  final moves = StringBuffer();
  var i = 0;
  while (!game.isOver) {
    final d = Direction.values[i++ % 4];
    final r = game.move(d);
    if (r.valid) {
      moves.write(d.code);
      game = r.game;
    }
  }
  return moves.toString();
}

void main() {
  final puzzle = buildPuzzle(1234, DailyRule.walls);
  final moves = playOut(puzzle);
  final game = replay(puzzle, moves).game!;

  DailyEntry entry({String? m, int? better = 88}) => DailyEntry(
    date: '2026-12-01',
    puzzleNo: 142,
    rule: 'walls',
    puzzle: puzzle.toJson(),
    moves: m ?? moves,
    result: {'score': 2340, 'maxTile': 256, 'betterThan': better},
  );

  setUpAll(() async {
    await initializeDateFormatting('tr');
    await initializeDateFormatting('en');
  });

  test('renkler', () {
    expect(tileEmoji(8), '⬜');
    expect(tileEmoji(32), '🟦');
    expect(tileEmoji(256), '🟧');
    expect(tileEmoji(2048), '🟪');
  });

  test('dört çeyrek; son çeyrek oyunun sonu', () {
    final story = emojiStory(puzzle, moves);
    expect(story.runes.length, 4);
    expect(story.endsWith(tileEmoji(game.maxTile)), isTrue);
    // Hiç oynanmamış oyun: dört çeyrek de başlangıç.
    expect(emojiStory(puzzle, ''), '⬜⬜⬜⬜');
  });

  test('Türkçe metin', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('tr'));
    final text = shareText(l10n, const Locale('tr'), entry());
    final lines = text.split('\n');
    expect(lines[0], 'İkizle #142 · Salı: Duvarlar');
    expect(lines[1], '${emojiStory(puzzle, moves)}  2.340 puan');
    expect(lines[2], 'En büyük: 256 · İlk %12');
    expect(lines[3], 'gulbyte.com/ikizle');
  });

  test('İngilizce; tek oyuncu ve başka cihazda oynanmış', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final text = shareText(
      l10n,
      const Locale('en'),
      entry(m: '', better: null),
    );
    expect(text.split('\n'), [
      'Ikizle #142 · Tuesday: Walls',
      '2,340 points',
      'Highest: 256',
      'gulbyte.com/ikizle',
    ]);
  });
}
